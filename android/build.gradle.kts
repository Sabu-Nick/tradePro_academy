allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
subprojects {
    // এখানে সরাসরি কনফিগার করছি, afterEvaluate ছাড়া
    if (project.hasProperty("android")) {
        val android = project.extensions.getByName("android")
        try {
            // Namespace সেট করার চেষ্টা
            val setNamespaceMethod = android.javaClass.getMethod("setNamespace", String::class.java)
            val getNamespaceMethod = android.javaClass.getMethod("getNamespace")

            if (getNamespaceMethod.invoke(android) == null) {
                setNamespaceMethod.invoke(android, "com.sabbir.${project.name.replace("-", "_")}")
            }
        } catch (e: Exception) {
            // পুরোনো ভার্সন হলে সরাসরি প্রপার্টি সেট করার চেষ্টা
            try {
                project.extra.set("android.namespace", "com.sabbir.${project.name}")
            } catch (inner: Exception) {}
        }
    }
}