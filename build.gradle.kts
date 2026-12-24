plugins {
    java
    id("com.gradleup.shadow") version "9.6.1"
}

group = "com.pinnaclesmp"
version = "1.2.2"

repositories {
    mavenCentral()
    maven("https://repo.papermc.io/repository/maven-public/")
}

// Keep the default on the oldest supported Minecraft API line. The override
// is for compatibility checks only; release builds use the stable default.
val paperApiVersion = providers.gradleProperty("paperApiVersion")
    .getOrElse("26.3.build.278-stable")

dependencies {
    compileOnly("io.papermc.paper:paper-api:$paperApiVersion")
    implementation("com.google.code.gson:gson:2.15.0")

    // Component formatting tests use the same Paper-provided Adventure API as the plugin.
    testImplementation("io.papermc.paper:paper-api:$paperApiVersion")
    testImplementation(platform("org.junit:junit-bom:6.1.3"))
    testImplementation("org.junit.jupiter:junit-jupiter")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher")
}

java {
    toolchain {
        languageVersion.set(JavaLanguageVersion.of(25))
    }
}

tasks.processResources {
    filteringCharset = "UTF-8"
    filesMatching("plugin.yml") {
        expand("version" to project.version)
    }
}

tasks.withType<JavaCompile>().configureEach {
    options.encoding = "UTF-8"
    options.release.set(25)
}

tasks.test {
    useJUnitPlatform()
}

tasks.shadowJar {
    archiveClassifier.set("")
    relocate("com.google.gson", "com.pinnaclesmp.lastseendiscord.lib.gson")
}

tasks.jar {
    enabled = false
}

tasks.assemble {
    dependsOn(tasks.shadowJar)
}

tasks.register("printVersion") {
    doLast {
        println(project.version)
    }
}

