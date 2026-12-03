// The JavaFX editor of AMV Flow (docs/FLOW_EDITOR_DESIGN.md 6).
//
//     gradle :amv-flow-editor:run                     an empty flow
//     gradle :amv-flow-editor:run -Pflow=<file>       open a flow file
//
// JavaFX comes from Maven Central for this computer's platform and is put
// on the class path (the launcher, amv.flow.editor.Main, is not a JavaFX
// Application, so no module path is needed).

plugins {
    application
}

val repoRoot = rootProject.extra["repoRoot"] as File
val amvFlowLibrary = rootProject.extra["amvFlowLibrary"] as String

// package-licenses/README.txt names this version and the tag of its source.
val fxVersion = "25.0.5"
val osName: String = System.getProperty("os.name").lowercase()
val osArch: String = System.getProperty("os.arch").lowercase()
val fxPlatform = when {
    osName.contains("win") -> "win"
    osName.contains("mac") -> if (osArch == "aarch64") "mac-aarch64" else "mac"
    else -> if (osArch == "aarch64") "linux-aarch64" else "linux"
}

dependencies {
    implementation(project(":amv-flow-native"))
    listOf("base", "graphics", "controls").forEach {
        implementation("org.openjfx:javafx-$it:$fxVersion:$fxPlatform")
    }
    testImplementation(platform("org.junit:junit-bom:5.13.4"))
    testImplementation("org.junit.jupiter:junit-jupiter")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher")
}

// The editor's model, without the engine or a window.
tasks.test {
    useJUnitPlatform()
}

application {
    mainClass = "amv.flow.editor.Main"
    applicationDefaultJvmArgs = listOf("--enable-native-access=ALL-UNNAMED")
}

tasks.named<JavaExec>("run") {
    systemProperty("amv.flow.library", amvFlowLibrary)
    workingDir = repoRoot
    (findProperty("flow") as String?)?.let { args(it) }
}

// A self-contained package of the editor: a Java runtime, the editor's
// jars, the engine library (with the DLLs next to it: Aravis's for the
// camera build) and the licences, made by jpackage (part of the JDK).
//
//     gradle :amv-flow-editor:jpackage                     build/package/AMV Flow Editor
//     gradle :amv-flow-editor:jpackage -PpackageType=msi   an installer, where jpackage
//                                                          has the tools for one (WiX
//                                                          on Windows, dpkg or rpm on
//                                                          Linux; dmg, pkg on macOS)
//
// A relative -PamvFlowLibrary is taken from the repository's root, where
// run loads it too; so the library always has a folder, with its DLLs and
// licences.
val libraryFile = repoRoot.resolve(amvFlowLibrary)
val packageInput = layout.buildDirectory.dir("package-input")
val packageDir = layout.buildDirectory.dir("package")

val stagePackage = tasks.register<Sync>("stagePackage") {
    dependsOn("installDist")
    from(layout.buildDirectory.dir("install/amv-flow-editor/lib"))
    from(libraryFile.parentFile) {
        include("*.dll", "*.so", "*.so.*", "*.dylib")
    }
    into(packageInput)
}

val cleanPackage = tasks.register<Delete>("cleanPackage") {
    delete(packageDir)
}

// The licences, in licenses of the package (package-licenses/README.txt
// says what is where): AMV's, JavaFX's notices, and for the camera build
// those of the DLLs next to the engine library, which
// tools/third_party_notices.sh writes there.
val libraryLicences = libraryFile.parentFile.resolve("licenses")
val licencesDir = layout.buildDirectory.dir("package-content/licenses")

val stageLicences = tasks.register<Sync>("stageLicences") {
    from(file("package-licenses"))
    from(repoRoot.resolve("LICENSE.md"), repoRoot.resolve("LICENSING.md"))
    from(libraryLicences)
    into(licencesDir)
}

tasks.register<Exec>("jpackage") {
    group = "distribution"
    description = "Packages the editor with a Java runtime and the engine library"
    dependsOn(stagePackage, stageLicences, cleanPackage)
    val type = (findProperty("packageType") as String?) ?: "app-image"
    val jpackage = File(System.getProperty("java.home"), "bin/jpackage").path
    doFirst {
        if (!libraryFile.exists()) {
            throw GradleException("no engine library at $libraryFile: run make build-flow-c first")
        }
        // No DLL is shipped without its licence.
        val notices = libraryLicences.resolve("THIRD-PARTY-DLLS.txt")
        val listed = if (notices.exists()) notices.readLines().toSet() else emptySet()
        val unlisted = libraryFile.parentFile.listFiles().orEmpty()
            .filter { it.name.endsWith(".dll") && it.name != libraryFile.name && it.name !in listed }
        if (unlisted.isNotEmpty()) {
            throw GradleException("no licence notice for ${unlisted.joinToString { it.name }}: "
                + "run tools/third_party_notices.sh ${libraryFile.parentFile}")
        }
    }
    commandLine(
        jpackage, "--type", type,
        "--name", "AMV Flow Editor",
        "--app-version", "0.2.1",
        "--input", packageInput.get().asFile.path,
        "--app-content", licencesDir.get().asFile.path,
        "--main-jar", "amv-flow-editor.jar",
        "--main-class", "amv.flow.editor.Main",
        "--java-options", "--enable-native-access=ALL-UNNAMED",
        // \$APPDIR: where jpackage puts the input files, the library among them.
        "--java-options", "-Damv.flow.library=\$APPDIR/${libraryFile.name}",
        "--dest", packageDir.get().asFile.path)
}
