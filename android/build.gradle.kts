allprojects {
    repositories {
        google()
        mavenCentral()
    }
}
extra["kotlin_version"] = "2.5.0"
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Flutter plugins may pin an old compileSdk; force API 37 for AAR metadata checks.
subprojects {
    fun forceCompileSdk37() {
        val androidExt = extensions.findByName("android") ?: return
        val setCompileSdk =
            androidExt.javaClass.methods.firstOrNull {
                it.name == "setCompileSdk" && it.parameterCount == 1
            } ?: androidExt.javaClass.methods.firstOrNull {
                it.name == "setCompileSdkVersion" &&
                    it.parameterCount == 1 &&
                    it.parameterTypes[0] == Int::class.javaPrimitiveType
            }
        setCompileSdk?.invoke(androidExt, 37)
    }

    // evaluationDependsOn(":app") can evaluate projects early; only use
    // afterEvaluate when the project has not been evaluated yet.
    if (state.executed) {
        forceCompileSdk37()
    } else {
        afterEvaluate { forceCompileSdk37() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
