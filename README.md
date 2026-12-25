<div align="center">
  <img src="source/app/AppIcon.png" width="94" alt="">
  <h1>S2050 Scan</h1>
  <p><strong>Vom Papierstapel zum durchsuchbaren PDF auf dem Mac.</strong><br>
  Für den Kodak Alaris S2050 über USB · macOS 14+ · Apple Silicon und Intel</p>
  <p><a href="https://github.com/roqpir/Alaris-S2050/releases/download/v0.15.0/S2050-Scan-0.15.0-macOS.zip"><strong>↓ Mac-App herunterladen · v0.15.0</strong></a> &nbsp; · &nbsp;
  <a href="https://github.com/roqpir/Alaris-S2050/releases/tag/v0.15.0">Versionshinweise</a> &nbsp; · &nbsp;
  <a href="source/README.md">Handbuch</a></p>
  <img src="docs/scan.png" width="792" alt="S2050 Scan im hellen Modus mit dem Profil Dokument, OCR, Leerseitenfilter und Komprimierung">
</div>

S2050 Scan fasst bis zu **100 A4-Vorderseiten** in einem PDF zusammen. Die App spricht den Scanner direkt per USB an und verarbeitet die Bilder lokal. Du brauchst weder ein Konto noch eine zusätzliche Scannerbibliothek.

> **Entwicklungsstand** · Unabhängiges, experimentelles Projekt. Der Stapelscan wurde mit v0.11 am Gerät bestätigt. Für v0.15.0 wurden Softwaretests mit simulierten Übertragungen und lokalen PDFs durchgeführt. Ein neuer Gerätetest steht aus, insbesondere für Farbe und 300/600 dpi. Der Scannerbetrieb ist auf die Vorderseite beschränkt.

## In drei Schritten zum ersten PDF

1. **Installieren.** Das [Release-ZIP](https://github.com/roqpir/Alaris-S2050/releases/latest) entpacken und „S2050 Scan.app“ nach „Programme“ ziehen. Die App ist lokal signiert und nicht notarisiert. Falls macOS den Start blockiert, prüfe die Herkunft, bevor du die App unter „Datenschutz & Sicherheit“ freigibst.
2. **Verbinden.** S2050 einschalten, per USB anschließen und andere Scanprogramme schließen. A4-Blätter einlegen und ein Profil wählen. Für Briefe empfiehlt sich „Dokument“.
3. **Scannen.** „Scan starten“ drücken, Dateinamen und Ziel wählen. Sobald der Einzug leer ist, erstellt die App das PDF. In der Vorschau kannst du die Seiten durchblättern.

## Neu in 0.15 · PDF-Ausgabe

**Ohne Scanner ausprobieren** · „PDF laden …“ wählen, einen vorhandenen Scan öffnen, die gewünschten Optionen aktivieren und „Kopie sichern …“ anklicken. Zum Prüfen der OCR die Kopie in Vorschau öffnen und mit ⌘F nach einem Wort suchen.

| Funktion | So arbeitet die App |
| --- | --- |
| **Text erkennen (OCR)** | Apple Vision erkennt Deutsch und Englisch auf dem Mac. Eine unsichtbare Textebene macht Bildseiten durchsuchbar. Namen und Zahlen können Erkennungsfehler enthalten. |
| **Automatischer Dateiname** | Datum, Uhrzeit, Profil und eine kurze ID ergeben beispielsweise `2026-12-25_14-30-02_Dokument_3FB8A621.pdf`. Der Vorschlag bleibt editierbar. Alternativ gibt es „Scan + Zeit“. |
| **Leere Seiten auslassen** | Fast weiße Seiten können entfallen. Bei sehr blassen Vorlagen das Ergebnis prüfen. Wenn alle Seiten leer erscheinen, bleibt das Ziel unverändert. |
| **PDF komprimieren** | JPEG mit ca. 200 dpi spart bei vielen Bildscans Platz. Die Komprimierung ist verlustbehaftet. Für feine Details oder Fotos ausgeschaltet lassen. |

Die drei Verarbeitungsschalter sind anfangs aus. Die App merkt sich deine Auswahl unabhängig vom Scanprofil. Der Export läuft seitenweise im Hintergrund. Das vollständige PDF eines neuen Scans bleibt zusätzlich im Arbeitsordner erhalten.

> Für unverschlüsselte Scan-PDFs bis 100 Seiten. Beim erneuten Export können Formulare, Links und Signaturen verloren gehen. Komprimierung wandelt Seiten in Bilder um. Für durchsuchbare Kopien zusätzlich OCR aktivieren. Originale aufbewahren.

## Welche Einstellung passt?

| Profil | Auflösung | Modus | Geeignet für |
| --- | ---: | --- | --- |
| Schnell | 150 dpi | Graustufen | Alltag und große Stapel |
| Dokument | 300 dpi | Graustufen | Briefe und Rechnungen |
| Farbe | 300 dpi | Farbe | Markierungen und Diagramme |
| Foto | 600 dpi | Farbe | Detailreiche A4-Vorlagen ohne Bildkorrekturen |
| Text · Schwarzweiß | 300 dpi | 1 Bit | Kontrastreiche Textseiten |

Die App merkt sich deine letzte Auswahl. Wenn du eine eigene Kombination einstellst, kannst du sie nach einem Profilwechsel über „Eigene Einstellungen“ wieder abrufen. Optional öffnet die App erfolgreich gespeicherte PDFs automatisch.

<img src="docs/foto.png" width="792" alt="Dunkler Modus mit Profil Foto, deaktivierten Bildkorrekturen und 209 MB geschätzten Arbeitsdateien pro Seite">

**Warum zeigt „Foto“ 209 MB an?** Das ist der geschätzte Platz für Rohdaten und TIFF pro A4-Seite. Das PDF kommt hinzu. Bei 600 dpi in Farbe spart die neue TIFF-Verarbeitung eine zusätzliche Bildkopie von rund 104 MB im Arbeitsspeicher. Die Datei auf der Festplatte bleibt in voller Auflösung erhalten.

## Abbrechen und Seiten wiederfinden

Mit **Esc** kannst du den Scan abbrechen. Die App versucht, vollständig geschriebene Seiten als Teil-PDF zu sichern. Die gewählte Zieldatei bleibt dabei unverändert. Sobald die fertige Datei zum Ziel kopiert wird, ist der Abbruch deaktiviert.

„Im Finder zeigen“ führt zum Ergebnis oder Arbeitsordner. Die App behält Rohbilder, TIFFs, PDF-Arbeitskopien und Protokolle lokal. Sie können vertrauliche Dokumente enthalten und werden nicht automatisch gelöscht.

```text
~/Library/Application Support/S2050 Scan/Scans/
```

## Selbst bauen und testen

Mit den Xcode Command Line Tools auf einem Mac mit grafischer Sitzung. Die Tests benötigen keinen Scanner.

```sh
cd source
sh test.sh
sh build-app.sh
app="dist/S2050 Scan.app/Contents/MacOS/S2050Scan"
"$app" --self-test
"$app" --ui-test
"$app" --export-test
```

[Terminal und Optionen](source/README.md#terminal) · [USB-Protokoll und Hardwaretests](source/PROTOKOLL.md) · [MIT-Lizenz](LICENSE)
