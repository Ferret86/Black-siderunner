# Spielplan – Arbeitstitel „Siderunner“

Stand: zweiter Entwurf. Was als „Empfehlung“ oder „offen“ markiert ist, ist noch nicht entschieden.

## 1. Idee in einem Satz

Ein handgemaltes 2D-Jump-’n’-Run, in dem eine Abenteurerin mit Kletterseil und Wurfhaken
durch versunkene Tempelanlagen läuft, klettert und schwingt.

Stilvorlage: `concept/heroine_concept_01.png`.

## 2. Spielkonzept

| Punkt | Stand | Anmerkung |
|---|---|---|
| Spieltyp | Klassisches Jump ’n’ Run mit freier Steuerung, kein Auto-Runner | Passt zum Erkunden von Ruinen |
| Kernbewegung | Laufen, Springen, Kanten greifen und hochziehen, Rutschen, Wandsprung | Im Prototyp vorhanden |
| Besonderheit | Wurfhaken als Multiwerkzeug, siehe 2a | Entschieden |
| Rätsel | Viele verschiedene Rätselarten, siehe 2b | Entschieden |
| Gefahren | Fallen und Tiere | Entschieden; keine Steinwächter, keine Rivalen-Expedition |
| Bosse | Jedes Level endet mit einem Höhepunkt, siehe 2d | Entschieden; Umfang je Level noch offen |
| Kampf | Kein Schusswaffenkampf; ausweichen oder Umgebung, Fallen und Haken nutzen | Empfehlung |
| Aufbau | Basislager als Zentrale, von dort in 4 Gebiete mit je 4–5 Leveln | Entschieden |
| Umfang | 3–5 Stunden Spielzeit | Entschieden |

## 2a. Der Wurfhaken

Der Haken ist das Hauptwerkzeug und bekommt nach und nach neue Funktionen:

1. **Schwingen** an Ankerpunkten (im Prototyp vorhanden).
2. **Ziehen:** Hebel aus der Ferne umlegen, Kisten heranziehen, lose Steine herausreißen.
3. **Tiere und Fallen:** Tiere von Kanten ziehen, Fallen aus sicherer Entfernung auslösen.
4. **Seilrutsche:** ein Seil zwischen zwei Punkten spannen, das als Abkürzung bleibt.
5. **Kletterhaken:** begrenzte Zahl selbst gesetzter Griffpunkte in weicher Wand.

## 2b. Rätselarten

Ziel ist große Vielfalt. Vorrat an Rätselarten, verteilt über die Gebiete:

- Druckplatten und schiebbare Blöcke
- Gewicht und Waagen
- Wasserstand ändern (Kisten schwimmen, Wege öffnen sich)
- Seilzüge und Gegengewichte
- Licht und Spiegel
- Drehbare Räume
- Klang (Glocken in richtiger Reihenfolge, Echo verrät Hohlräume)
- Feuer und Eis
- Glyphen entziffern (Symbole sammeln, später Inschriften lesen)
- Dunkelheit mit Fackel (nur der Lichtkreis ist sichtbar; Fackel zündet Seile und Feuerschalen an)

Regeln gegen Wiederholung:

- Jedes Level führt entweder ein neues Element ein oder kombiniert zwei bekannte auf neue Art.
- Kein Rätseltyp kommt öfter als dreimal vor, ohne dass sich etwas daran ändert.
- Neue Elemente werden erst gefahrlos gezeigt, dann unter Druck abgefragt.

## 2c. Gebiete und Reihenfolge der Mechaniken

| Gebiet | Neues Werkzeug | Neue Rätsel, Fallen und Tiere |
|---|---|---|
| 1 Dschungelruine | Laufen, Springen, Kanten greifen; Haken zum Schwingen | Druckplatten, Blöcke, Waagen, Pfeilfallen, einstürzende Böden; Affen, Skorpione |
| 2 Höhlen und Wasser | Haken zieht Objekte; Fackel | Wasserstand, Dunkelheit, Seilzüge, Tauchen (eventuell); Fledermäuse, Krokodile |
| 3 Tempelinneres | Wandsprung und Rutschen; Glyphen lesen | Licht und Spiegel, drehbare Räume, Klang, Pendelklingen |
| 4 Sturmheiligtum | Seilrutsche und Kletterhaken | Feuer und Eis, bewegliche Plattformen, Kombination aller Mechaniken |

Wetter (Sturm, Regen, Blitze) ist vor allem Optik und Stimmung, keine eigene Spielmechanik.

## 2d. Bosse und Level-Höhepunkte

Jedes Level endet mit einem Höhepunkt. Bosse sind keine Schusswaffenkämpfe, sondern
Kletter- und Rätselaufgaben: große Tiere oder Tempelmechanismen, die man mit Haken,
Fallen und Umgebung bezwingt.

Offen ist der Umfang: Ein voller Boss in jedem der 16–20 Level ist sehr viel Arbeit.
Vorschlag: pro Gebiet ein großer Boss am Ende, in den übrigen Leveln ein kleinerer
Abschluss (Fluchtsequenz, großes Tier, Abschlussrätsel).

## 2e. Basislager, Rückkehr und Ausrüstung

- **Basislager:** ruhige Zentrale zwischen den Leveln. Von hier wählt man Gebiete an,
  sieht seine Funde und verbessert Ausrüstung. Hier liegen auch die stillen Momente.
- **Rückkehr:** Frühere Level lassen sich vom Lager aus erneut betreten. Sie enthalten
  sichtbare, aber anfangs unerreichbare Kammern, die sich mit späteren Werkzeugen öffnen.
- **Ausrüstung verbessern:** längeres Seil, länger brennende Fackel, mehr Atem,
  zusätzliche Kletterhaken – bezahlt mit Funden aus den Leveln.
- **Sammelobjekte:** Relikte mit kurzen Texten zur Geschichte des Ortes und ein Tagebuch
  mit Skizzen der Heldin.

## 2f. Optional und gestrichen

Optional, später entscheiden:

- Zwischensequenzen an Schlüsselstellen.
- Tauchpassagen.
- Freischaltbare Outfits. Mit der Gliederpuppe sind sie günstig (nur Teilbilder tauschen)
  und eignen sich als Belohnung für vollständig gesammelte Relikte.
- Fluchtsequenzen (rollender Fels, steigende Flut) als kleine Level-Höhepunkte.

Gestrichen: Steinwächter, Rivalen-Expedition, Bestzeiten, schwerer Zusatzmodus,
Wetter als Spielmechanik.

## 3. Technik

- **Engine:** aktuelle stabile Godot-4-Version, GDScript.
- **Auflösung:** Basis 1920×1080, skaliert auf andere Formate; Steam Deck wird mitgetestet.
- **Spielfigur:** `CharacterBody2D` mit klarer Zustandsmaschine (Stand, Lauf, Sprung, Fall, Kante, Schwingen, Rutschen).
- **Spielgefühl:** Coyote-Time, Sprungpuffer, variable Sprunghöhe – von Anfang an eingebaut.
- **Level:** Kollision über einfache Kacheln, darüber gemalte Bausteine; Hintergründe als Parallax-Ebenen.
- **Eingabe:** Tastatur und Gamepad, frei belegbar.
- **Steam:** Anbindung über das Plugin GodotSteam (Erfolge, Cloud-Spielstände).
- **Repo:** Godot-Projekt im Ordner `game/`, Grafikquellen in `art/`, Dokumente in `docs/`.

## 4. Grafik-Pipeline

Die größte Schwierigkeit: Eine gemalte Figur muss in jeder Animation gleich aussehen.
KI-Bilder Frame für Frame zu erzeugen liefert das nicht zuverlässig.

**Empfehlung: Figur als Gliederpuppe in Godot (Cut-out-Animation).**

1. Ein sauberes Figurenbild in neutraler Seitenansicht erzeugen (Higgsfield, wenige Credits).
2. Die Figur in Einzelteile zerlegen (Kopf, Haare, Oberkörper, Arme, Beine, Tuch, Seil).
3. In Godot mit Knochen versehen (`Skeleton2D`) und animieren.

Vorteile: Die Figur bleibt immer identisch, Animationen sind beliebig flüssig und lassen sich
jederzeit nachbessern, und es kostet fast keine Credits.
Nachteil: Starke Drehungen des Körpers sind nur begrenzt möglich.

Damit die Animationen wirklich sauber werden:

- Körperteile überlappen an den Gelenken und werden als verformbare Flächen gebunden,
  damit Knie, Ellbogen und Taille weich knicken statt zu brechen.
- Beine und Arme folgen Zielpunkten (IK), damit Füße fest stehen und Hände Kanten wirklich greifen.
- Haare, Halstuch und Seil schwingen physikalisch nach.
- Übergänge zwischen Animationen werden überblendet statt hart geschnitten.
- Für gedrehte Hände, Füße und Kopfhaltungen gibt es Wechselbilder.

**Qualitätsprüfung:** Zuerst entsteht nur die Laufanimation. Überzeugt sie nicht,
wechseln wir auf die Blender-Lösung, bevor weiterer Aufwand entsteht.

**Ausweichlösung: 3D-Modell in Blender**, das mit Mal-Optik zu Sprites gerendert wird.
Das erlaubt jede Bewegung, braucht aber ein gutes Modell und deutlich mehr Aufwand.

**Umgebung:** Hintergrundebenen und Level-Bausteine werden mit dem Konzeptbild als
Stilvorlage erzeugt und von Hand zusammengesetzt. Bilderzeugung kostet Credits und
passiert nur nach Freigabe.

## 5. Meilensteine

| Nr. | Ziel | Ergebnis |
|---|---|---|
| M0 | Projekt aufsetzen | Godot-Projekt im Repo, startet mit leerer Testszene |
| M1 | Bewegungs-Prototyp | Graue Testfigur läuft, springt, klettert, schwingt in einem Testlevel |
| M2 | Figur | Gliederpuppe der Heldin mit Stand, Lauf, Sprung, Fall, Kante, Schwingen |
| M3 | Vertical Slice | Ein vollständiges Level mit fertiger Grafik, Ton, Menü und Speicherpunkt |
| M4 | Steam-Seite | Steam-Zugang, Shop-Seite mit Trailer und Bildern, Wunschlisten sammeln |
| M5 | Inhalte | Alle Level der 4 Gebiete, Fallen, Gegner, Sammelobjekte |
| M6 | Demo | Spielbare Demo, Rückmeldungen einholen |
| M7 | Feinschliff und Veröffentlichung | Balancing, Erfolge, Steam Deck, Übersetzung (Deutsch und Englisch), Release |

M1 kommt bewusst vor der Grafik: Wenn sich die Bewegung mit grauen Kästen gut anfühlt,
lohnt sich der Aufwand für die Figur.

## 6. Steam – was früh zu beachten ist

- Steam verlangt pro Spiel eine einmalige Gebühr von 100 US-Dollar sowie Steuer- und Bankangaben.
- Nach der Zahlung gilt eine Wartezeit von 30 Tagen bis zur ersten Veröffentlichung.
- Die Shop-Seite muss mindestens zwei Wochen vor dem Release als „Demnächst“ öffentlich sein.
- Shop-Seite und Spielversion werden von Valve geprüft; das dauert jeweils einige Werktage.
- KI-erzeugte Inhalte müssen im Inhaltsfragebogen angegeben werden; Valve zeigt das auf der Shop-Seite an.
- Die Shop-Seite früh zu veröffentlichen lohnt sich, weil Wunschlisten den Start bestimmen.

## 7. Risiken

- **Nähe zu Tomb Raider:** Name, Figur und Bildsprache müssen eigenständig bleiben
  (kein Zopf, keine Doppelpistolen, kein ähnlicher Titel).
- **Stiltreue der KI-Grafik:** Bausteine aus verschiedenen Erzeugungen passen nicht immer
  zusammen; feste Stilvorlagen und Nacharbeit sind nötig.
- **Umfang:** 16–20 Level sind viel. Notfalls auf 3 Gebiete kürzen.

## 8. Entscheidungen

Entschieden:

- Figur als Gliederpuppe in Godot, mit Qualitätsprüfung an der Laufanimation.
- Umfang 3–5 Stunden mit schrittweise neuen Mechaniken.
- Spielelemente laut Abschnitt 2 bis 2f.

Noch offen:

1. Name der Heldin und Titel des Spiels.
2. Umfang der Bosse: voller Boss in jedem Level oder ein großer Boss pro Gebiet (siehe 2d).
3. Die optionalen Punkte aus 2f.
