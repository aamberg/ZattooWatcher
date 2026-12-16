# ZattooWatcher

**ZattooWatcher** ist eine Anwendung für Roku OS (z. B. für Roku TV-Sticks und Roku Smart-TVs), mit der du Zattoo-Streams komfortabel auf deinem Gerät nutzen kannst.

---

## 📑 Inhalt

- [Über das Projekt](#-über-das-projekt)
- [Features](#-features)
- [Voraussetzungen](#-voraussetzungen)
- [Installation (Sideloading)](#-installation-sideloading)
- [Entwicklung](#-entwicklung)
- [Lizenz](#-lizenz)

---

## ℹ️ Über das Projekt

ZattooWatcher wurde entwickelt, um eine einfache, moderne und performante Möglichkeit zu bieten, Zattoo auf Roku-Geräten zu nutzen. Die App basiert auf BrightScript / SceneGraph für Roku OS und präsentiert sich ab Version 2.0.0 im **Material 3 Dark-Tonal-Design** (Cool Midnight Slate & Sky Blue).

---

## ✨ Features

- 🎨 **Material 3 für TV (v2.0.0):** Durchgängiges Dark-Tonal-Design mit schwebenden Navigationsleisten, abgerundeten Karten, Roboto-Typografie und dynamischer Icon-Einfärbung
- 📺 **Live-TV:** Streamen von Live-Fernsehkanälen mit schwebender Kanalleiste (`LIVE`-Badge und abgerundeten Senderkarten)
- 📑 **EPG / Programmübersicht:** Übersicht über das aktuelle und kommende Programm mit abgerundeter Live-Vorschau, nahtlosem Vollbild-Übergang und direktem Planen von Aufnahmen für zukünftige Sendungen
- ⏺️ **Aufnahmen (Recorded TV):** Aufgenommene und geplante Sendungen durchsuchen, abspielen und löschen
- 👥 **Multi-Profil-Unterstützung:** Mehrere Profile mit eigenen Favoriten (bis zu 30 Kanäle inkl. Senderlogos & Toggle-Schaltern), Avataren und optionalem PIN-Schutz
- 🌙 **OLED-Bildschirmschoner:** Automatischer, rein schwarzer Bildschirmschoner bei Inaktivität (außer bei laufender Vollbild-Wiedergabe) mit wanderndem Logo und Uhrzeit sowie konfigurierbarem Timeout (`1 Minute`, `5 Minuten`, `Aus`) unter **Settings → Account**
- ⚡ **Schnelle Navigation:** Für die Bedienung per Roku-Fernbedienung optimiert

---

## 📋 Voraussetzungen

Bevor du die App installierst, stelle sicher, dass du Folgendes hast:
1. Ein **Roku-Gerät** (Streaming Stick, Express, Streambar oder Roku TV).
2. Einen **Zattoo-Account** (Free, Premium oder Ultimate).
3. Dein Roku-Gerät und dein Computer müssen sich im **selben WLAN-Netzwerk** befinden.

---

## 🚀 Installation (Sideloading)

Da sich die App aktuell in der Entwicklung befindet, erfolgt die Installation über den Roku Developer Mode:

### 1. Developer Mode auf dem Roku-Gerät aktivieren
Nutze deine Roku-Fernbedienung oder die Roku-Fernbedienungs-App und drücke folgende Tastenkombination:
- **Home** (3x)
- **Hoch / Up** (2x)
- **Rechts / Right** (1x)
- **Links / Left** (1x)
- **Rechts / Right** (1x)
- **Links / Left** (1x)
- **Rechts / Right** (1x)

Notiere dir die **IP-Adresse** deines Roku-Geräts sowie das vorgegebene Passwort (oder lege ein neues fest). Das Gerät startet anschließend neu.

### 2. App-Paket herunterladen oder erstellen
**Option A: Aktuelles Release herunterladen (empfohlen)**
1. Lade die Datei `ZattooWatcher.zip` vom [aktuellen GitHub-Release](https://github.com/aamberg/ZattooWatcher/releases/latest) herunter.

**Option B: App-Paket manuell erstellen**
1. Klone das Repository:
   ```bash
   git clone https://github.com/aamberg/ZattooWatcher.git
   cd ZattooWatcher
   ```
2. Erstelle das Paket unter Windows mit PowerShell (`.\build.ps1` erzeugt `source\dist\apps\ZattooWatcher.zip`) oder packe den Inhalt des Verzeichnisses `source/` manuell als `.zip`-Datei (mit `manifest`, `components/`, `source/` etc. im Wurzelverzeichnis des Archivs).

### 3. App auf das Roku-Gerät hochladen
1. Öffne einen Webbrowser auf deinem PC/Mac und gib die IP-Adresse deines Roku-Geräts ein (z. B. `http://192.168.1.50`).
2. Melde dich mit dem Benutzernamen `rokudev` und dem zuvor festgelegten Passwort an.
3. Klicke auf **Upload** und wähle die erstellte `.zip`-Datei aus.
4. Klicke auf **Install**. Die App startet automatisch auf deinem TV!

---

## 🛠️ Entwicklung

- **Programmiersprache:** BrightScript
- **UI-Framework:** Roku SceneGraph (RSG)

---

## 📄 Lizenz

Dieses Projekt steht unter der [MIT-Lizenz](LICENSE).

---

> **Hinweis:** *ZattooWatcher steht in keiner offiziellen Verbindung zu Zattoo. Alle Produktnamen und Marken sind Eigentum der jeweiligen Inhaber.*