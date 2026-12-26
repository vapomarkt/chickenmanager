# ChickenManager 🐔🥚

Offline-First **Flutter Android- & Tablet-App** (iOS-kompatibel) für die Hobby- und Kleingeflügelhaltung in Deutschland – entwickelt mit praxiserprobten Funktionen aus Geflügelhaltung, Tiermedizin, Fütterung, Wirtschaftlichkeit und Outdoor-UX.

## Funktionsumfang

- **Heute im Stall (Dashboard & Outdoor-UX):**
  - 1-Tap Eier-Zähler nach Eifarbe (Braun, Weiß, Grün/Oliv, Schoko, Creme) inkl. Stallwahl, Qualitäts-Tags (`Windei`, `Dünne Schale`, `Doppeldotter`, `Kaputt`) & Rückgängig-Snackbar
  - Priorisierte **Warnbanner**: Aktiver Eier-Wartezeit-Blocker, Aufstallungspflicht, fällige ND-Impfung, Schalenmängel-Frühwarnung, Futter-Reichweite knapp, hoher Körneranteil, Brut-Meilensteine & Quarantäne-Countdown
  - Heute fällige Stallaufgaben mit 1-Tap „Erledigt“ oder „Morgen“
  - **Natives Android Homescreen-Widget** („+1 Ei“ direkt vom Startbildschirm ohne App-Start!)
  - Kontrastreiches **Outdoor-Hell-** & **Stall-Dunkel-Theme**, adaptive **Handy- (`NavigationBar`) & Tablet-Oberfläche (`NavigationRail` + Zweispaltigkeit)**

- **Herde, Ställe & Gesundheit:**
  - Vorgefertigte Ställe (**Hauptstall** & **Nebenstall**), beliebig erweiterbar
  - Einzeltier-Profile mit Foto, Rasse, Geschlecht, Körpergröße, Fußring (Farbe/Nr.), Eifarbe, Schlupf-/Kaufdatum, Alter, Kaufpreis, Herkunft, Gewichtskontrolle & Status (`Legereif`, `Jungtier`, `Glucke`, `Mauser`, `Krank`, `Quarantäne`)
  - Saubere Abgangs-Buchung (Verkauf, Tod/Raubtier, Schlachtung) mit automatischem Eintrag ins Bestandsregister
  - **Gesundheit & ND-Impfpflicht:** Behandlungslog, Entwurmung, Parasiten/Milben, ND-Impfkalender inkl. Charge & Foto der Impfbescheinigung sowie automatischem **Eier- & Fleisch-Wartezeit-Blocker**

- **Eier, Frische-Bestand (FIFO) & Eierkasse:**
  - 14-Tage-Legekurve & **bereinigte Legequote (%)** (Hähne, Küken, Glucken, Mausernde und kranke Tiere verfälschen die Quote nicht)
  - **FIFO Frische-Lagerbestand** nach Legedatum (≤18 Tage frisch, 19–28 Tage kühlen, >28 Tage abgelaufen)
  - Eier-Verwendung & **Eierkasse** (Eigenverbrauch, verschenkt, verkauft inkl. Nachbarn/Einnahmen, Bruteier, verworfen)

- **Stallplan, Reinigung & Futter-Vorratsverwaltung:**
  - Praxisnahe Reinigungs- & Wartungsroutinen (Kotbrett, Tränken, Grundreinigung, Milbenkontrolle mit **Sommer-/Winter-Intervall**, Sandbad, Hühnerklappe, Zaun) – Timer startet ab *tatsächlichem* Erledigungsdatum neu, inkl. Offline-Push-Erinnerungen
  - Vorratsverwaltung für Alleinfutter, Körnermix, Muschelgrit, Zusätze, Einstreu & Hygiene inkl. **Tagesbedarfs- & Reichweiten-Prognose („reicht noch X Tage“)**, Körneranteil-Warnung (>30 %), MHD-Check, Meldebestand, automatischer Einkaufsliste & Kassenbon-Foto

- **Finanzen, Brut, Deutsches Bestandsbuch & Backup:**
  - **2-Ebenen-Selbstkosten pro Ei** (laufende Betriebskosten vs. Vollkosten inkl. Investitionen) + kalkulatorischer Eigenwert
  - **21-Tage-Brutkalender** (Natur- & Kunstbrut) mit Schier-Erinnerungen (Tag 7 & 14), Schlupfphase (Tag 18), 1-Klick-Kükenübernahme & Aufzucht-Leitfaden
  - **Bestandsregister (§ 2 GeflPestSchV)**, TSK-Stichtagserinnerung (01.01.), Aufstallungspflicht-Checkliste sowie **PDF-Export** (Bestandsregister & ND-Impfnachweise, **Urlaubsvertretungs-Kurzplan**) und **CSV-Export**
  - **100 % Offline-First SQLite** + vollständiges **ZIP-Backup (DB + Fotos)** mit direkter Sicherung & Wiederherstellung über **Google Drive** (Android Teilen / Dateiauswahl)

## Entwicklung & Build

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Die fertige Android-APK liegt nach dem Build unter `build/app/outputs/flutter-apk/app-release.apk` (sowie ggf. in `releases/`).
