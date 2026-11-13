/**
 * Migrates legacy Workspaces/{ws}/Teams/{team}/Members docs into
 * Workspaces/{ws}/Members with team_ids + team_roles, then deletes the
 * legacy team Members docs.
 *
 * Usage:
 *   node scripts/migrate_team_members_to_workspace.mjs
 *   node scripts/migrate_team_members_to_workspace.mjs --dry-run
 *   GOOGLE_APPLICATION_CREDENTIALS=path/to/sa.json node scripts/migrate_team_members_to_workspace.mjs
 *
 * Auth: Application Default Credentials, or a service-account JSON via
 * GOOGLE_APPLICATION_CREDENTIALS / --credentials <path>.
 */

import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';

const require = createRequire(import.meta.url);

function loadAdmin() {
  try {
    return require('firebase-admin');
  } catch {
    console.error(
      'Missing firebase-admin. Install with:\n' +
        '  npm install --no-save firebase-admin\n',
    );
    process.exit(1);
  }
}

const PROJECT_ID = 'devhub-d1367';
const args = process.argv.slice(2);
const dryRun = args.includes('--dry-run');
const credIdx = args.indexOf('--credentials');
const credentialsPath =
  (credIdx >= 0 ? args[credIdx + 1] : null) ||
  process.env.GOOGLE_APPLICATION_CREDENTIALS ||
  null;

const admin = loadAdmin();

function initFirebase() {
  if (admin.apps.length) return;
  const options = { projectId: PROJECT_ID };
  if (credentialsPath) {
    const json = JSON.parse(readFileSync(resolve(credentialsPath), 'utf8'));
    options.credential = admin.credential.cert(json);
  } else {
    options.credential = admin.credential.applicationDefault();
  }
  admin.initializeApp(options);
}

function asString(value, fallback = '') {
  if (value == null) return fallback;
  return String(value);
}

function asStringList(value) {
  if (!Array.isArray(value)) return [];
  return value.map((v) => String(v)).filter((v) => v.length > 0);
}

function asStringMap(value) {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return {};
  return Object.fromEntries(
    Object.entries(value).map(([k, v]) => [String(k), asString(v)]),
  );
}

function unique(list) {
  return [...new Set(list)];
}

async function migrate() {
  initFirebase();
  const db = admin.firestore();
  const FieldValue = admin.firestore.FieldValue;

  const workspacesSnap = await db.collection('Workspaces').get();
  console.log(
    `Found ${workspacesSnap.size} workspace(s)${dryRun ? ' [DRY RUN]' : ''}`,
  );

  let migratedMembers = 0;
  let deletedLegacyDocs = 0;
  let teamsTouched = 0;

  for (const workspaceDoc of workspacesSnap.docs) {
    const workspaceId = workspaceDoc.id;
    const teamsSnap = await workspaceDoc.ref.collection('Teams').get();
    if (teamsSnap.empty) continue;

    console.log(`\nWorkspace ${workspaceId}: ${teamsSnap.size} team(s)`);

    for (const teamDoc of teamsSnap.docs) {
      const teamId = teamDoc.id;
      const teamData = teamDoc.data() || {};
      const legacyMembersSnap = await teamDoc.ref.collection('Members').get();
      if (legacyMembersSnap.empty) {
        console.log(`  Team ${teamId}: no legacy Members`);
        continue;
      }

      teamsTouched += 1;
      console.log(
        `  Team ${teamId}: migrating ${legacyMembersSnap.size} member doc(s)`,
      );

      for (const memberDoc of legacyMembersSnap.docs) {
        const uid = memberDoc.id;
        const data = memberDoc.data() || {};
        const role = asString(data.role);
        const memberRef = workspaceDoc.ref.collection('Members').doc(uid);
        const existingSnap = await memberRef.get();
        const existing = existingSnap.exists ? existingSnap.data() || {} : {};

        const teamIds = unique([
          ...asStringList(existing.team_ids),
          ...asStringList(data.team_ids),
          teamId,
        ]);
        const teamRoles = {
          ...asStringMap(existing.team_roles),
          ...asStringMap(data.team_roles),
        };
        if (role) teamRoles[teamId] = role;

        const payload = {
          id: uid,
          workspace_id: asString(
            data.workspace_id || existing.workspace_id,
            workspaceId,
          ),
          member_name: asString(
            data.member_name || existing.member_name || data.login || uid,
          ),
          login: asString(data.login || existing.login || uid),
          email: asString(data.email || existing.email),
          avatar_url: asString(data.avatar_url || existing.avatar_url),
          role: role || asString(existing.role) || teamRoles[teamId] || '',
          joined_at: asString(
            data.joined_at ||
              existing.joined_at ||
              new Date().toISOString(),
          ),
          invited_by:
            data.invited_by ?? existing.invited_by ?? null,
          team_ids: teamIds,
          team_roles: teamRoles,
        };

        const isLead =
          role.toLowerCase().includes('lead') ||
          role.toLowerCase().includes('admin');

        if (dryRun) {
          console.log(
            `    [dry-run] upsert Members/${uid} team_ids=${JSON.stringify(teamIds)}`,
          );
        } else {
          await memberRef.set(payload, { merge: true });
          await workspaceDoc.ref.set(
            { memberUids: FieldValue.arrayUnion(uid) },
            { merge: true },
          );
          await teamDoc.ref.set(
            {
              'member ids': FieldValue.arrayUnion(uid),
              ...(isLead
                ? { 'team lead ids': FieldValue.arrayUnion(uid) }
                : {}),
            },
            { merge: true },
          );
        }
        migratedMembers += 1;
      }

      // Delete legacy team Members only after successful upserts.
      for (const memberDoc of legacyMembersSnap.docs) {
        if (dryRun) {
          console.log(`    [dry-run] delete Teams/${teamId}/Members/${memberDoc.id}`);
        } else {
          await memberDoc.ref.delete();
        }
        deletedLegacyDocs += 1;
      }

      // Keep team index arrays aligned with migrated ids.
      const memberIds = asStringList(teamData['member ids']);
      if (!dryRun && memberIds.length === 0) {
        const ids = legacyMembersSnap.docs.map((d) => d.id);
        if (ids.length) {
          await teamDoc.ref.set(
            {
              'member ids': FieldValue.arrayUnion(...ids),
              'members count': ids.length,
              'updated at': new Date().toISOString(),
            },
            { merge: true },
          );
        }
      }
    }
  }

  console.log('\nDone.');
  console.log(`  Teams with legacy Members: ${teamsTouched}`);
  console.log(`  Member docs upserted:      ${migratedMembers}`);
  console.log(`  Legacy docs deleted:       ${deletedLegacyDocs}`);
  if (dryRun) {
    console.log('  (dry-run — no writes performed)');
  }
}

migrate().catch((error) => {
  console.error('\nMigration failed:', error.message || error);
  if (String(error.message || error).includes('Could not load the default credentials')) {
    console.error(
      '\nProvide credentials, e.g.:\n' +
        '  set GOOGLE_APPLICATION_CREDENTIALS=path\\to\\serviceAccount.json\n' +
        '  node scripts/migrate_team_members_to_workspace.mjs\n' +
        'or:\n' +
        '  gcloud auth application-default login\n',
    );
  }
  process.exit(1);
});
