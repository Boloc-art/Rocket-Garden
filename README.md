# Rocket Garden – Version 0.7.1 – Fröhliche Musik

Offline-Tower-Defense für Felix. Godot 4.7.2, Android ARM64, 07.12.2026.

## Installieren und fortsetzen

Rocket_Garden_v0.7.1.apk als Update über die vorhandene App installieren.
Paketname de.flypix.rocketgarden und Signierschlüssel entsprechen den bisherigen
Versionen; der Versionscode wurde auf 11 erhöht. Level-Fortschritt, Diamanten,
Forschung, Münzen und Türme aus dem bisherigen Speicherformat werden übernommen.
Alte Forschungsstufen behalten ihre Werte und erhalten zwei zusätzliche Stufen.
Neue Fähigkeiten beginnen unerforscht. Ein laufender alter Versuch setzt an der
bisher gespeicherten Welle fort und hat jetzt insgesamt zwölf Wellen.

## Neue Hintergrundmusik in Version 0.7.1

Die bisherige getragene Musik wurde durch eine eigene, fröhliche Komposition in
C-Dur mit 108 Schlägen pro Minute ersetzt. Eine helle Marimba-Melodie, kurze warme
Akkorde, ein bewegter Bass und zurückhaltende Percussion bilden eine etwa
35,56 Sekunden lange Schleife mit 16 Takten. Die Melodie variiert zwischen den
Phrasen; längere Pausen und kurze Raumreflexionen halten den Hintergrund leicht.

Die Musik bleibt unabhängig von den Soundeffekten ein- und ausschaltbar. Beide
Einstellungen und der Spielstand werden beim Update übernommen. Die neue Quell-WAV-Datei
ist Stereo-PCM mit 32 kHz und 16 Bit. Der Musikpegel in der App bleibt unverändert.
Die zugehörige MP3-Datei ist eine Hörprobe zum Anhören außerhalb der App.

Modelle, Landschaften, Bedienung und Spielregeln entsprechen Version 0.7.0.
Die neue Komposition lässt sich mit audio/synthesize_music.py neu erzeugen.

## Der Realismus-Test in Version 0.7.0

Diese Version gestaltet die 3D-Welt neu. Materialien besitzen eigene Oberflächen-
strukturen und Normal- und Rauheitskarten. Metall, Lack, Hitzeschutz, Chitin,
Beton, Gras, Sand und Fels reagieren unterschiedlich auf das Licht. Himmel und
Reflexionen, gerichtete Schatten, Umgebungsverdeckung und zurückhaltendes Leuchten
verbinden die Modelle mit ihrer Umgebung. Vulkan- und Mondmissionen haben eigene
Lichtstimmungen. Im Mond-Biom ist atmosphärischer Nebel deaktiviert.

Die sieben Türme bleiben Saturn, Ariane, Shuttle, Laser, Meteor, Tesla und Orbital.
Die Raketen haben detailliertere Silhouetten, Triebwerksglocken, Leitungen, Ringe,
Flossen und Montagebauteile. Starship trägt eine gekachelte Hitzeschutzfläche.
Betonfundamente, Halterungen, Warnmarkierungen und Versorgungsgestelle ergänzen
die Abschussplätze. Die Turmliste zeigt gerenderte Bilder dieser Modelle.

Die Gegner sind gepanzerte, insektenartige Organismen mit animierten Gliedmaßen.
Panzerling und Panzerkoloss haben sichtbare überlappende Platten; Brutmutter trägt
Eisäcke, Phantome besitzen schmale Rückenfortsätze und heilende Typen organische
Sporen- und Leuchtstrukturen. Tarnung, Heilung, Schalenbruch und Belohnungen folgen
weiterhin den bisherigen Regeln.

Das Gelände erstreckt sich über den bebaubaren Bereich hinaus. Neue Gräser,
Felsformen, Baumkronen, Ufer, Schotterwege und industrielle Gebäude ersetzen große
Teile der bisherigen Landschaftsdarstellung. Wege, Bauverbote und gespeicherte
Turmpositionen sind unverändert. Die sechs Landschaftstypen und 50 Missionen bleiben.
Abgas und Explosionsrauch verwenden weiche, eigens erzeugte Texturen. Lava besitzt
eine animierte Krustentextur mit getrenntem Leuchten in den Rissen. Die Vorschau
zeigt eine arrangierte Spielsituation mit den tatsächlichen Modellen und Effekten.

### Kamera

Zwei Finger auf dem Gelände auseinanderziehen, um näher heranzuzoomen. Im
vergrößerten Bild lässt sich die Kamera mit einem Finger verschieben. Mit zwei
Fingern wieder zusammenziehen, um zur Gesamtansicht zurückzukehren. Eine gewählte
Bauvorschau wird weiterhin gezogen und erst durch **Platzieren** gebaut. Die
Kamerageste kauft keine Türme. Am Rechner zoomt das Mausrad über dem Gelände.

### Grafikmodus

Im Pausenmenü steht **Grafik: Detailreich** beziehungsweise **Grafik: Flüssig**.
Detailreich verwendet Schatten, Umgebungsverdeckung, Leuchten und Kantenglättung.
Flüssig reduziert diese Effekte. Die Auswahl wird gespeichert und verändert den
laufenden Versuch nicht. Ein Grafikwechsel erfordert keinen Neustart des Levels.
Texturen und Modelle werden wiederverwendet; statische Teile werden nach Material
zusammengefasst. Das Spiel ist auf maximal 60 Bilder pro Sekunde begrenzt.

### Umfang der Prüfung

Die gesamte Kampagne mit 50 Leveln und 600 Wellen wurde in 0.7.0 automatisch
abgeschlossen. Zusätzliche Prüfungen decken Kameragesten, Bauplatzberechnung nach
Zoom und Verschieben, unabhängige Tarnmaterialien, nach außen gerichtete
Raketengeometrie und die gespeicherten Grafikoptionen ab. Die echte Bedienung der
Levelauswahl, der Weiter- und Wiederholen-Schaltflächen sowie des Grafikschalters
wurde mit Szenenwechseln und erhaltenem Fortschritt geprüft.

Die Darstellung wurde unter Linux mit OpenGL in allen sechs Landschaftstypen
kontrolliert. Ein Test auf einem physischen Android-Gerät wurde nicht durchgeführt;
die Leistung und Lesbarkeit auf Felix' Gerät müssen praktisch bestätigt werden.

### Artwork weiterentwickeln

Die neue Grafik liegt in visuals/realism.gd. Materialien und Texturen sind unter
visuals/textures gespeichert, die Turmbilder unter visuals/icons. Die Texturen
lassen sich mit Python, NumPy und Pillow durch visuals/synthesize_materials.py
neu erzeugen. Das Spiel selbst benötigt Python nicht. Turmbilder neu rendern:

    godot --windowed --resolution 384x384 --path . --script res://visuals/render_thumbnails.gd -- --capture-icons

Die Szene verwendet den Compatibility-Renderer. Die Implementierung nutzt dessen
aktuell verfügbare Material-, Schatten- und Nachbearbeitungsfunktionen. Grundlagen:
https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html

## Lesbare Levelfenster in Version 0.6.3

Die Levelauswahl nutzt jetzt die verfügbare Fläche des Bildschirms. Sie wird beim
Aufbau nicht mehr wegen einer kurzzeitig falschen Mindesthöhe mitsamt der Schrift
verkleinert. Die Levelkarten verwenden Schriftgröße 30 statt 14. Seitennavigation,
Überschrift und Zurück-Schaltfläche sind ebenfalls größer. Gesperrte Level haben
eine hellere Beschriftung, damit die Freischaltbedingung lesbar bleibt.

Die neun Seiten mit je bis zu sechs Karten bleiben erhalten. Bei wenig Höhe kann
der Kartenbereich gewischt werden; Navigation und Zurück bleiben außerhalb dieses
Bereichs erreichbar. Fortschritt und Freischaltbedingungen sind unverändert.

Auch das Abschlussfenster nach Sieg oder Niederlage ist breiter und höher. Der
Ergebnistext verwendet Schriftgröße 32 statt 21, die Hauptschaltfläche Schriftgröße
30 statt 18. Die feste Begrenzung des Textbereichs aus 0.6.2 bleibt wirksam.

Geprüft sind alle neun Seiten und alle 50 Karten, der Rückweg zum Spiel und das
Anklicken eines freigeschalteten Levels einschließlich tatsächlichem Szenenwechsel.
Ein zusätzlicher Test prüft weiterhin Sieg, Forschung, Rückkehr zum Ergebnisfenster,
Weitergehen und Wiederholen mit erhaltenen Diamanten.

    godot --headless --path . --script res://tests/test_level_selection.gd -- --dialog-test

Die Ansichten wurden bei 2400×1080, 1600×1000 und 1600×600 gerendert. Ein physischer
Android-Test wurde hier nicht durchgeführt; die Lesbarkeit auf Felix' Gerät ist
noch praktisch zu bestätigen.

## Abschlussfenster in Version 0.6.2

Das Ergebnisfenster nach Sieg oder Niederlage bleibt auf dem Bildschirm. Der
umgebrochene Ergebnistext liegt jetzt in einem eigenen, bei Bedarf wischbaren
Textbereich; die Schaltflächen bleiben darunter fest erreichbar. Damit kann eine
kurzzeitig falsche Mindesthöhe des Texts beim Aufbau das Fenster nicht mehr auf
mehrere Bildschirmhöhen vergrößern. Die fertige Schaltflächenzeile wird bei der
abschließenden Zentrierung mit berücksichtigt.

Nach einem Sieg führt **Nächstes Level** ins nächste freigeschaltete Level. Im
letzten Level und bei einer Niederlage heißt die Schaltfläche **Level erneut
spielen**. Die beiden Wege verändern keine bereits verdienten Diamanten.

Geprüft sind Sieg, Wiederholung, Niederlage und das Finale bei drei Bildschirmhöhen
mit zusätzlichen Sicherheitsabständen. Ein gesonderter Bedienungstest klickt
vom Sieg in den Forschungsbaum, zurück ins Ergebnisfenster und auf **Nächstes
Level**. Er prüft den tatsächlichen Szenenwechsel nach Level 2 und den erhaltenen
Spielstand. Ebenso wird der Neustart nach einer Niederlage bedient.

Dieser Bedienungstest kann in Godot ohne Android-Gerät ausgeführt werden:

    godot --headless --path . --script res://tests/test_level_dialog.gd -- --dialog-test

Er verwendet eine eigene Test-Speicherdatei. Die Dialoge wurden unter Linux bei
2400×1080, 1600×1000 und 1600×600 gerendert und mit simulierter eingeschränkter
Höhe geprüft. Kein Test auf einem physischen Android-Gerät wurde durchgeführt.

## Höhenkorrektur in Version 0.6.1

Die gesamte Bedienoberfläche wird bei kleinerer nutzbarer Höhe gleichmäßig
verkleinert. Die rechte Leiste behält dadurch genügend Platz für Startknopf,
Musikschalter und eine nutzbare Turmliste. Spielfeld, Reichweitenanzeige und
Berührungspositionen werden auf die angepasste Ansicht abgestimmt. Auch die
Levelauswahl und der Forschungsbaum bleiben innerhalb der verfügbaren Höhe.

Android-Sicherheitsabstände werden nach dem Start, bei Größenänderungen und nach
der Rückkehr zur App erneut berücksichtigt. Kurzzeitig veraltete Hochformat-
Abmessungen bei der Bildschirmdrehung werden verworfen. Die Vollbild-Breite bleibt
dynamisch; die Darstellung wird nicht verzerrt.

Geprüft: verfügbare logische Höhen 900, 720, 600 und 540 mit zusätzlichen oberen
und unteren Abständen von 0, 48 und 100 Einheiten. Startknopf, Turmliste und Menüs
bleiben im sichtbaren Bereich. Die verschiebbare Bauvorschau und der tatsächliche
Bestätigungsknopf funktionieren auch nach der Skalierung. Ein Gerätetest unter
Android steht weiterhin aus; diese Prüfungen bilden Fenstergrößen und Abstände nach.

## Neu in Version 0.6.0

Die Oberfläche passt sich der tatsächlichen Bildschirmbreite an. Das Spielfeld
und die rechte Bedienleiste nutzen auch breite Handyformate; das Seitenverhältnis
wird erweitert, statt rechts einen schwarzen Balken freizuhalten. Android-Sicherheits-
abstände für Kameraausschnitte und Systembereiche werden berücksichtigt.

Die Turmliste hat keinen sichtbaren Scrollbalken. Finger oder Maus auf der Liste
halten und nach oben/unten ziehen. Ein Wisch wählt keinen Turm aus und kauft nichts.

Turm auswählen, anschließend die durchsichtige Vorschau auf dem Gelände ziehen.
Erst **Platzieren** baut den Turm und zieht Münzen ab. Ungültige Plätze werden
angezeigt und lassen sich nicht bestätigen. **Abbrechen** verwirft die Vorschau.
Auch Antippen einer neuen Position versetzt die Vorschau. Bereits gebaute Türme
bleiben an ihrer Position und werden weiterhin durch Antippen verbessert.

Seit 0.7.1 läuft die eigene fröhliche Hintergrundmusik in einer etwa
35,56 Sekunden langen Schleife.
**Musik an/aus** und **Effekte an/aus** sind unabhängig und werden gespeichert.
Die bisherige Soundeinstellung bleibt erhalten. Musik ist zunächst eingeschaltet;
Pause hält auch die Musikwiedergabe an. Die Musik blendet beim Einschalten weich ein.

## Kampagne: 50 Missionen, 600 Wellen

Jede Mission hat genau zwölf Wellen. In Welle 6 erscheint ein Zwischenboss, in
Welle 12 ein Endboss. Level 50 hat in Welle 12 zwei Endbosse.
Der erste Sieg in einem Level bringt zwei Diamanten und schaltet das nächste frei.
Wiederholungen und Niederlagen vergeben keine zusätzlichen Diamanten. Insgesamt
sind 100 Diamanten erspielbar. Die Levelauswahl bietet neun Seiten mit je bis zu
sechs Missionen. Es gibt keine Werbung, Käufe oder Onlinefunktionen.

Die sechs Landschaftswelten Garten, Kristallbucht, roter Canyon, Froststation,
Mondbasis und Vulkanfestung kehren in weiteren Sektoren mit veränderten Wegen,
anderer Dekoverteilung und zunehmender Gegnerstärke wieder. Das Finale ist eine
Vulkanmission. Die ersten sechs Wegführungen bleiben für alte Spielstände erhalten.

Jeder Versuch beginnt mit 15 Leben. Das Startgeld steigt ab späteren Sektoren von
240 auf bis zu 560 Münzen. Münzpreise der Türme bleiben gleich. Alle Türme dürfen
auf geeignetem Boden frei platziert werden. Wege, Ufer, Lava, Krater und größere
Dekorationen bleiben frei; ein Hinweis erklärt ungültige Plätze. Neue Landschaft
berücksichtigt bereits gespeicherte Türme, sodass deren Positionen erhalten bleiben.

## Türme, Formen und Sounds

| Turm | Preis | Schaden | Radius | Schüsse/s | Angriff und Klang |
| --- | ---: | ---: | ---: | ---: | --- |
| Saturn | 90 | 9 | 4,7 | 1,8 | Kleine Raketen; kurzer, tiefer Raketenstoß |
| Ariane | 130 | 24 | 4,8 | 0,6 | Explosion Radius 1,65; schwerer Start und Explosionsgeräusch |
| Shuttle | 110 | 5 | 4,5 | 1,0 | Frost −40 % Tempo für 2 s; eisiger Luftstoß mit Kristallklang |
| Laser | 165 | 40 | 5,6 | 0,8 | Sofortiger rosa-weißer Strahl; abfallender Laserimpuls |
| Meteor | 210 | 60 | 5,0 | 0,45 | Brennender Fels fällt 0,70 s; Flächenschaden Radius 2,3 beim Einschlag; Rauschen und tiefer Aufprall |
| Tesla | 190 | 18 | 4,8 | 1,0 | Kettenblitz auf maximal 3 Ziele, Folgeziele 80/64 %; elektrisches Knistern |
| Orbital | 260 | 110 | 7,0 | 0,32 | 0,65 s Zielerfassung, dann Energiesäule; aufladender Klang und bassreicher Einschlag |

Laser wird in Level 2 freigeschaltet, Meteor in Level 3, Tesla in Level 4 und Orbital
in Level 5. Freigeschaltete Türme stehen auch beim Wiederholen früherer Missionen bereit.

Die vier neueren Formen orientieren sich an Spectrum, Long March 5, Falcon Heavy
und Starship. Sie sind eigene stilisierte Spielmodelle. Herstellerreferenzen:

- https://isaraerospace.com/spectrum
- https://www.cnsa.gov.cn/english/n6465652/n6465653/c6809587/content.html
- https://www.spacex.com/vehicles/falcon-heavy/Falcon
- https://new.spacex.com/vehicles/starship

Alle zwölf Sounddateien sind eigene prozedural erzeugte Aufnahmen, ohne fremde
Soundbibliotheken. Eine Wiedergabegruppe mit 16 Stimmen erlaubt gleichzeitige
Waffen- und Einschlagsgeräusche. Stummschalten stoppt laufende Klänge; Pause hält
sie an. audio/synthesize_audio.py enthält die Erzeugung und benötigt nur für eine
Neuerzeugung Python und NumPy. Das Spiel selbst braucht beides nicht.

## Monster kommen nach und nach dazu

Innerhalb jeder Mission setzt die folgende Staffelung neu ein. Bereits eingeführte
Typen bleiben in späteren Wellen enthalten. Die Level-Freigaben aus 0.5.0 bleiben
bestehen, sodass Spezialgegner erst in fortgeschrittenen Missionen auftreten.

| Ab Welle | Ab Level | Neuer Gegnertyp |
| --- | --- | --- |
| 1 | 1 | Einfacher Flitzer; in Wellen 1 und 2 ausschließlich dieser normale Typ |
| 3 | 1 | Zäher, langsamer Gegner |
| 6 | 1 | Schneller Sprinter |
| 9 | 6 | Phantom: 4,2 s sichtbar, 1,8 s getarnt |
| 10 | 6 | Panzerling: Schale bricht, kleiner schneller Kernling kommt zum Vorschein |
| 11 | 9 | Regenerator: heilt alle 3 s bis zu zwölf Prozent seines Maximallebens |

Der Panzerling hat 130 Basisleben in der äußeren Phase und der Kernling 55. Die
Geschwindigkeit steigt von 0,82 auf 1,8. Erst das Besiegen des Kernlings bringt
25 Münzen und zählt als ein besiegtes Monster; die Schale vergibt keine doppelte
Belohnung. Eine einzelne Flächenexplosion trifft nicht beide Phasen gleichzeitig.

Phantome haben 52 Basisleben und laufen mit 2,15. Regeneratoren haben 130 Basisleben
und laufen mit 1,05. Die Werte werden mit Welle und Level skaliert. Frost und Zeitfeld
wirken auf alle diese Gegnertypen. Flächenschaden kann getarnte Phantome treffen;
direkte Zielerfassung erfordert während der Tarnung das erforschte Phasenradar.

## Vier verschiedene Bosse

Zwischenboss in Welle 6 und Endboss in Welle 12 wechseln abhängig von Mission und
Welle zwischen vier Typen. Im Finale von Level 50 stehen zwei unterschiedliche
Endbosse auf dem Weg.

| Boss | Fähigkeit | Sinnvolle Antwort |
| --- | --- | --- |
| Panzerkoloss | Langsame Panzerphase (Tempo 0,45); beim Bruch entsteht am selben Wegpunkt ein kleinerer Kern mit weniger Leben und Tempo 1,35. Die Belohnung gibt es nur beim endgültigen Besiegen. | Panzerbrecher und genügend Feuerkraft nach dem Schalenbruch |
| Brutmutter | Setzt nach 4 s und dann alle 6 s zwei kleine Flitzer frei; höchstens acht pro Brutmutter. | Flächenschaden gegen die Brut in ihrer Nähe |
| Phantomkönig | 4,8 s sichtbar, dann 1,4 s getarnt. Für den Spieler bleibt eine blasse Silhouette sichtbar. | Phasenradar und Flächenschaden |
| Heilschamane | Heilt alle 4 s andere Monster im Radius 4,5 um acht Prozent ihres Maximallebens. Keine Selbstheilung, kein Überheilen. | Verbündete schnell ausschalten und den Schamanen nicht lange mitlaufen lassen |

## Forschungsbaum mit kombinierten Voraussetzungen

Der Baum ist als scrollbare Grafik mit Verbindungslinien aufgebaut. Oben stehen
Grundlagen, darunter Kombinationen und weiter unten aktive Fähigkeiten. Jede Karte
zeigt Rang, Wirkung, Voraussetzungen und Preis. Beim Aufwerten bleibt die aktuelle
Scrollposition erhalten. Käufe und kostenloses Neuverteilen sind zwischen Wellen
oder nach einem Level möglich. Während einer laufenden Welle ist die Ansicht
pausiert und es können keine Forschungskäufe erfolgen.

### Grundlagen: jeweils fünf Stufen

| Zweig | Bonus je Stufe | Maximum | Preise pro Stufe |
| --- | ---: | ---: | --- |
| Schaden | +8 % | +40 % | 2 / 3 / 4 / 5 / 6 Diamanten |
| Reichweite | +5 % | +25 % | 2 / 3 / 4 / 5 / 6 Diamanten |
| Feuerrate | +6 % | +30 % | 2 / 3 / 4 / 5 / 6 Diamanten |

Die alten drei Stufen entsprechen unverändert den ersten drei Stufen des neuen
Baums. Diese dauerhafte Forschung ist zusätzlich zu den bisherigen Münz-Upgrades
pro einzelnem Turm wirksam. Diese Münz-Upgrades haben weiterhin jeweils drei Stufen:
Schaden ×1,20, Reichweite ×1,10 und Feuerrate ×1,15 pro gekaufter Stufe.

### Kombinationen: jeweils drei Stufen

| Ausbau | Voraussetzungen | Wirkung | Preise |
| --- | --- | --- | --- |
| Präzisionsmatrix | Schaden 2 + Reichweite 2 | Jeder vierte Schuss verursacht +25/50/75 % Schaden; ein Lichtblitz zeigt den verstärkten Schuss. | 3 / 4 / 5 |
| Panzerbrecher | Schaden 2 + Feuerrate 2 | +20/40/60 % Schaden an äußeren Panzerling- und Panzerkoloss-Schalen. | 3 / 4 / 5 |
| Phasenradar | Reichweite 2 + Feuerrate 2 | Jeder Turm enttarnt Phantome und Phantomkönige im Radius 3/4,5/6, sodass Türme mit ausreichender Waffenreichweite sie angreifen können. | 3 / 4 / 5 |

### Aktive Fähigkeiten

Nach dem Erforschen werden die Fähigkeiten rechts im Spiel bedienbar. Sie können
nur während einer laufenden Welle eingesetzt werden. Abklingzeiten verwenden die
Simulationszeit und berücksichtigen daher Pause und 2×-Tempo.

| Fähigkeit | Voraussetzungen | Stufen und Wirkung | Abklingzeit | Preise |
| --- | --- | --- | --- | --- |
| Zeitfeld | Präzisionsmatrix 1 + Phasenradar 1 | Drei Stufen: alle Monster für 5 s um 40/50/60 % verlangsamen. | 45/40/35 s | 4/5/6 |
| Orbitalsalve | Präzisionsmatrix 1 + Panzerbrecher 1 | Drei Stufen: bis zu 3 sichtbare, am weitesten fortgeschrittene Monster mit 200/250/300 Schaden pro Ziel treffen. | 65/60/55 s | 4/5/6 |
| Überladung | Zeitfeld 1 + Orbitalsalve 1 + Schaden 3 | Zwei Stufen: 6 s +15 % Schaden und +60/85 % Feuerrate für alle Türme. | 55/45 s | 6/7 |

Die Orbitalsalve lässt sich nicht auf ein leeres Feld verschwenden. Bei der
Neuverteilung werden Grundlagen und alle abhängigen Ausbauten zurückgesetzt und
exakt die ausgegebenen Diamanten erstattet. Aktive Buffs enden dabei; laufende
Abklingzeiten bleiben erhalten. Die 100 erspielbaren Diamanten erlauben eine
Spezialisierung, aber noch nicht das gleichzeitige Maximieren jedes Knotens.

## Speichern

Fortschritt, belohnte Level, Grundlagen, neue Forschung, beide Audioeinstellungen und der
laufende Versuch werden gemeinsam in einer atomar ersetzten JSON-Datei gespeichert.
Aktive Fähigkeiten und Abklingzeiten gehören zum Wellenstart-Speicherpunkt.
Beim Schließen während einer Welle beginnt diese Welle beim Öffnen neu, mit den
Münzen, Türmen und Fähigkeitstimerwerten vom damaligen Start. Käufe und Aktionen
innerhalb der unterbrochenen Welle werden entsprechend zurückgesetzt.

Das bisherige Speicherformat Version 2 bleibt kompatibel; fehlende neue Felder
bekommen sinnvolle Anfangswerte. Auch ursprüngliche Version-1-Spielstände werden
weiterhin übernommen. Bereits abgeschlossene Level geben keine weiteren Diamanten.

## Prüfen und weiterentwickeln

Godot 4.7.2 verwenden und project.godot importieren. F6/F5 startet das Spiel.
Die Spiellogik steht in main.gd, die neuen 3D-Modelle und Materialien in
visuals/realism.gd; eigene Audio-Dateien liegen in audio/.

Gezielte Funktionsprüfungen:

    godot --headless --path . -- --self-test --quick-test

Vollständiger Durchlauf aller 50 Missionen und 600 Wellen:

    godot --headless --path . -- --self-test

Die Tests verwenden eine eigene Speicherdatei. Geprüft werden Waffen, Spezialeffekte,
freie Baupositionen, Landschaftsmerkmale, Speicherübernahme, Tarnung und Radar,
Aufbrechen der Schale, Belohnung erst beim endgültigen Besiegen, begrenzte Heilung,
kombinierte Voraussetzungen, tatsächliche Forschungsboni, aktive Wirkungen,
Abklingzeiten, Neuverteilung und Sound-Wiedergabe mit mehreren Stimmen.

Der komplette Kampagnentest verwendet reguläres Startgeld, verdiente Münzen und
erspielte Forschung. Eine automatische Strategie baut und verbessert sechs Türme,
wählt Bauorte und verwendet erforschte aktive Fähigkeiten. Alle 600 Wellen wurden
in Version 0.7.0 damit erfolgreich abgeschlossen. Die gezielten Funktionsprüfungen
einschließlich aller 600 Wellendefinitionen wurden ebenfalls erneut ausgeführt. Dies ersetzt keinen persönlichen Balancetest.
Die zwölf WAV-Dateien wurden außerdem auf unterschiedliche Inhalte, nutzbaren Pegel,
korrektes PCM-Format und begrenzte Spitzenpegel geprüft. Die Oberfläche wurde unter
Linux in 1600×1000, 1920×1080, 2400×1080 und 2520×1080 gerendert und visuell
kontrolliert. Zusätzliche Tests prüfen unabhängige Audioeinstellungen, Wischen
über Turmkarten, verschiebbare Bauvorschau ohne Abbuchung und alle Bossfähigkeiten. Ein Start oder Audiotest auf einem physischen
Android-Gerät oder Emulator wurde hier nicht durchgeführt.

Android-Export: ARM64, Mindest-SDK 24, Ziel-SDK 36, signierter Debug-Testbuild.
Zum Neuaufbau benötigt man die passenden Godot-Android-Vorlagen, Android SDK,
Build Tools und Java. Für Updates den separat gesicherten privaten Rocket-Garden-
Signierschlüssel verwenden und den Versionscode erhöhen. Der Schlüssel ist nicht
im Projektarchiv enthalten. Signatur, Update-Zertifikat, 16-KiB-ZIP-Ausrichtung,
Paketversion und das Fehlen von Android-Berechtigungen wurden geprüft.

Godot: MIT, siehe GODOT_LICENSE.txt. Schrift: siehe fonts/LICENSE.txt.
Eigene Audioerzeugung: siehe audio/LICENSE.txt, audio/synthesize_audio.py und
audio/synthesize_music.py. Die Musik verwendet ebenfalls nur eigene Synthese.
