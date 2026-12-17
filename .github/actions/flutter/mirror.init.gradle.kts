// Maven Central turns shared CI machines away with "429 Too Many Requests".
// Google keeps a mirror of it, which takes its place here.
val mirror = "https://maven-central.storage-download.googleapis.com/maven2/"

fun RepositoryHandler.useMirror() =
    withType<MavenArtifactRepository>().configureEach {
        if (url.host == "repo.maven.apache.org") setUrl(mirror)
    }

beforeSettings {
    pluginManagement.repositories {
        // Check Google and the Maven Central mirror before the plugin portal,
        // which redirects unknown plugins to Maven Central.
        google()
        maven(mirror)
        gradlePluginPortal()
        useMirror()
    }
    dependencyResolutionManagement.repositories.useMirror()
}

allprojects {
    buildscript.repositories.useMirror()
    repositories.useMirror()
}
