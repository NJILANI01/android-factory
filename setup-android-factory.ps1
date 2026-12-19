param(
    [string]$RepoPath = ".",
    [string]$AppName = "My Application",
    [string]$BannerText = "PWA Orchestrator OK",
    [switch]$Push
)

$ErrorActionPreference = "Stop"
Set-Location $RepoPath

$dirs = @(
    ".github\workflows",
    "app\src\main\java\com\example\myapplication",
    "app\src\main\res\values"
)
foreach ($d in $dirs) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$safeAppName = [System.Security.SecurityElement]::Escape($AppName)
$safeBanner = $BannerText.Replace('"', '\"')

$files = @{
    "app\src\main\java\com\example\myapplication\MainActivity.kt" = @"
package com.example.myapplication

import android.app.Activity
import android.os.Bundle
import android.widget.TextView

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val view = TextView(this).apply {
            text = "$safeBanner"
            textSize = 22f
            setPadding(48, 96, 48, 48)
        }
        setContentView(view)
    }
}
"@
    "app\src\main\AndroidManifest.xml" = @"
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <application
        android:allowBackup="true"
        android:dataExtractionRules="@xml/data_extraction_rules"
        android:fullBackupContent="@xml/backup_rules"
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:supportsRtl="true"
        android:theme="@style/Theme.MyApplication">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:label="@string/app_name"
            android:theme="@style/Theme.MyApplication">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

    </application>

</manifest>
"@
    "app\src\main\res\values\themes.xml" = @"
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.MyApplication" parent="android:Theme.Material.Light.NoActionBar" />
</resources>
"@
    "app\src\main\res\values\strings.xml" = @"
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">$safeAppName</string>
</resources>
"@
    ".github\workflows\build-apk.yml" = @"
name: Build Android APK

on:
  workflow_dispatch:
  push:
    branches: [ "main" ]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5

      - uses: actions/setup-java@v5
        with:
          distribution: temurin
          java-version: "21"

      - uses: gradle/actions/gradle-build-action@v4

      - name: Build Debug APK
        run: ./gradlew assembleDebug --no-daemon

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: app-debug-apk
          path: app/build/outputs/apk/debug/*.apk
          retention-days: 7
"@
}

foreach ($entry in $files.GetEnumerator()) {
    $normalized = ($entry.Value -replace "`r`n", "`n") -replace "`n", "`r`n"
    $fullPath = Join-Path (Get-Location) $entry.Key
    [System.IO.File]::WriteAllText($fullPath, $normalized, $utf8NoBom)
}

if ($Push) {
    git add .
    git commit -m "chore: update android-factory structure and manifest"
    git push origin main
}
