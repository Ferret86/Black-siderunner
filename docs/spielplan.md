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
| Bosse | Ein Boss am Ende jedes der vier Gebiete, siehe 2d | Entschieden |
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

Es gibt vier Bosse: je einen am Ende jedes Gebiets. Bosse sind keine Schusswaffenkämpfe,
sondern Kletter- und Rätselaufgaben: große Tiere oder Tempelmechanismen, die man mit
Haken, Fallen und Umgebung bezwingt.

Die übrigen Level enden mit einem kleineren Höhepunkt (großes Tier, Abschlussrätsel
oder Fluchtsequenz).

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

**Entscheidung: Die Heldin ist ein 3D-Modell mit Anime-Optik (Cel-Shading) vor gemalter 2D-Kulisse.**
Die Gliederpuppe wurde verworfen (unsauber ausgeschnitten, Animationen wirkten billig).

1. Figurenblatt im Anime-Stil als Vorlage: `art/heroine/heroine_anime_sheet_01.png`.
2. Daraus ein 3D-Modell mit Skelett (Wege siehe unten).
3. In Godot bekommt das Modell einen Toon-Shader (flache Schatten, dunkle Kontur),
   damit es wie gezeichnet aussieht.
4. Animationen laufen auf dem Skelett: beliebig flüssig, mit Überblendung zwischen Bewegungen,
   Zielpunkten für Hände und Füße (IK) und nachschwingenden Haaren, Tuch und Seil.

Wege zum Modell:

- **KI-Umwandlung Bild zu 3D (Higgsfield):** schnell, kostet Credits; Gesicht und Hände
  werden oft unsauber und brauchen Nacharbeit in Blender.
- **VRoid Studio (kostenlos, am eigenen PC):** sauberstes Anime-Gesicht und fertiges Skelett,
  Kleidung muss von Hand angepasst werden.

**Qualitätsprüfung:** Zuerst entsteht nur Modell plus Laufanimation im Spiel.
Erst wenn das überzeugt, folgen die übrigen Bewegungen.

### 4a. Stand der Figur (Dezember 2026)

Der Weg über Higgsfield ist umgesetzt: Das Modell hat ein Skelett mit 24 Gelenken und
wird im Spiel mit Toon-Shader in ein 2D-Bild gerendert (`game/scripts/heroine_view.gd`).

| Bewegung | Quelle | Stand |
|---|---|---|
| Stehen, Joggen, Sprung, Fall, Landung, Rutschen, Hängen, Schwingen, Leiter | gekaufte Clips, zugeschnitten mit `game/tools/extract_anims.gd` | im Spiel |
| Anlaufen, Abbremsen, Umdrehen | zur Laufzeit aus Tempo und Beschleunigung | im Spiel |
| Hochziehen an der Kante | von Hand gebaut (`game/tools/make_climb.gd`) | im Spiel, abgenommen |
| Stufe hochstemmen (bis 80 px) | von Hand gebaut (`game/tools/make_climb.gd`) | im Spiel, abgenommen |
| Schwingen am Wurfhaken | Clip plus Körperdynamik zur Laufzeit; Hände werden zur Laufzeit ans Seil gesetzt, Hakenseil in `game/scripts/grapple_line.gd` | im Spiel, Abnahme offen; Hände greifen nicht sichtbar zu (Modell hat keine Fingergelenke) |
| Hängendes Seil: greifen, klettern, Schwung holen | von Hand gebaut (`game/tools/make_climb.gd`), Seil als Gliederkette in `game/scripts/rope.gd` | im Spiel, vorerst so belassen; frei ausschwingendes Seil evtl. noch beruhigen |

Regeln für neue Bewegungen:

- Gekaufte Clips kosten je 8 Credits. Vor jedem Kauf werden Vorschau und Preis gezeigt.
- Was es im Katalog nicht passend gibt, wird kostenlos von Hand gebaut.
- Jede Bewegung wird als GIF im Testlevel abgenommen (`docs/preview/`).

Bekannte Lücken:

- Der Stufen-Clip ist für 64 px hohe Stufen gebaut; andere Höhen sind ungeprüft.
- Niedrige Kanten, die sie ohne Hängen direkt erklimmt, nutzen noch den Hochzieh-Clip.
- Die Haare am Hinterkopf schwingen nach (per Shader, ohne Gelenke); Ausrüstung und der vordere Zopf noch nicht.

**Umgebung:** Hintergrundebenen und Level-Bausteine werden mit dem Konzeptbild als
Stilvorlage erzeugt und von Hand zusammengesetzt. Bilderzeugung kostet Credits und
passiert nur nach Freigabe.

## 5. Meilensteine

| Nr. | Ziel | Ergebnis |
|---|---|---|
| M0 | Projekt aufsetzen | Godot-Projekt im Repo, startet mit leerer Testszene |
| M1 | Bewegungs-Prototyp | Graue Testfigur läuft, springt, klettert, schwingt in einem Testlevel |
| M2 | Figur | 3D-Heldin im Spiel mit Stand, Lauf, Sprung, Fall, Kante, Stufe, Rutschen, Schwingen (Stand: 4a) |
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

- Figur als 3D-Modell mit Cel-Shading (Abschnitt 4), Bewegungen einzeln per GIF abgenommen.
- Umfang 3–5 Stunden mit schrittweise neuen Mechaniken.
- Spielelemente laut Abschnitt 2 bis 2f.

Noch offen:

1. Name der Heldin und Titel des Spiels.
2. Die optionalen Punkte aus 2f.

## 4b. Erstes Level (Graubox)

`game/scenes/level_1.tscn` – „1-1 Der Weg zur Ruine“. Startet als Hauptszene;
F1 wechselt zur Testbahn. Übersicht: `docs/preview/level_1_uebersicht.png`.

Reihenfolge: Laufen und Stufen → harmloser Graben → offene Lücke → Stacheln → zwei Kanten → Seil über der Grube
(schwingen) → langes Seil an der Klippe (klettern) → ein Hakenring über einer harmlosen Senke →
Druckplatte, Kiste und Tor → Schlucht mit zwei Hakenringen → zwei brüchige Platten → Ziel.
Acht Kontrollpunkte; R setzt zum letzten zurück (Kisten kehren an ihren Platz zurück); Uhr und Sturzzähler laufen mit.

Rätselbausteine (erstes Element aus Gebiet 1): Kiste (`game/scripts/crate.gd`, wird durch Dagegenlaufen
geschoben), Druckplatte und Tor (in `level_base.gd`). Das Tor ist offen, solange sie oder eine Kiste auf
der Platte steht. Im Level läuft sie zuerst selbst über die Platte und sieht das Tor auf- und zugehen,
dann muss sie die Kiste zurück auf die Platte schieben.

- Level werden aus Listen gebaut (`game/scripts/level_base.gd`): Blöcke, Seile, Hakenringe,
  Kontrollpunkte, Ziel, Schilder. Ein neues Level ist eine Datei wie `game/scripts/level_1.gd`.
- `game/tests/level_1_test.gd` spielt das Level automatisch vom Start bis zum Ziel (rund 46 s, ohne Sturz)
  und prüft Tor, Platte und den Ausstieg aus der Senke. Nach jeder Änderung an Level oder Bewegung laufen lassen.
- Kiste schieben: Sie nimmt die vom Autor gelieferte Pose ein (Schulterstoß: seitlich, Arme vor der Brust,
  Kopf eingezogen, hinteres Bein gestreckt). `game/tools/make_push.gd` überträgt die Pose aus der
  Mixamo-FBX auf ihr Skelett und speichert `push_r.res` und gespiegelt `push_l.res`; die FBX selbst liegt
  nicht im Repo. Im Spiel wird die Figur so gesetzt, dass Kopf und Schulter an der Kiste liegen, und die
  Füße werden in kleinen Schritten nachgezogen. Vorschau: `docs/preview/heldin_schieben.gif`.
  Die Pose ist ein einzelnes Standbild; die Anstrengung (Rücken stemmt mit jedem Schritt, Schultern wiegen,
  Kopf nickt, schweres Atmen) wird im Spiel dazugerechnet. Kisten bewegen sich mit 70 px/s.
  Die Kiste kommt langsam in Gang. Sie lässt sich über Kanten schieben und fällt dann (für spätere
  Rätsel); `may_fall = false` hält eine einzelne Kiste oben. Fällt sie in die Tiefe, steht sie wieder an
  ihrem Platz. In 1-1 bleibt die Kiste an Kanten stehen (`crates_kept` in `level_base.gd`), weil sie oben gebraucht wird. Übergänge in die Pose und heraus dauern rund 0,3 s; läuft sie auf eine Kiste zu, stemmt sie sich schon 70 px davor (`PUSH_BRACE`), und kein Fuß taucht beim Überblenden in den Boden.
  Offen: kein echter Schiebe-Clip.
- Kiste ziehen: F (Gamepad B) halten, wenn sie direkt vor der Kiste steht; sie bleibt der Kiste zugewandt,
  Weglaufen zieht die Kiste mit, Hinlaufen schiebt wie gehabt. Haltung vorläufig von Hand gebaut
  (`_pull_pose` in `heroine_view.gd`: zurückgelehnt, Knie gebeugt, Hände an der Oberkante); eine Pose vom
  Autor fehlt noch. Vorschau: `docs/preview/heldin_ziehen.gif`.
- Stacheln (erste Falle aus Gebiet 1): Liste `spikes` in `level_base.gd`; Berühren kostet einen Sturz und
  setzt zum Kontrollpunkt zurück. Vorschau: `docs/preview/level_1_stacheln.gif`.
- Erster Gegner: Skorpion (`game/scripts/scorpion.gd`, Liste `scorpions` im Level). Läuft auf seinem Stück Boden
  hin und her; sieht er die Heldin, bäumt er sich auf (0,45 s Warnung) und sticht nach vorn. Berührung kostet einen
  Sturz, Kampf gibt es nicht: drüberspringen. Ein gemaltes Bild mit vier Posen (2 Credits), Bewegung im Code.
  In 1-1 zwischen den beiden Lücken, Kontrollpunkt direkt davor. Vorschau: `docs/preview/level_1_skorpion.gif`.
- Treffer-Reaktion: `Player.hit()` wirft sie rückwärts vom Hindernis weg (1,0 s ohne Steuerung, rotes Blinken, die Kamera bleibt so lange stehen), erst
  danach folgt der Neustart. Animation: Meshy-Clip „BeHit_FlyUp“ (8 Credits), von `tools/extract_anims.gd` zerlegt in
  `hurt` (Flug, auf die Flugzeit im Spiel gestaucht) und `down` (auf dem Rücken liegen).
  Vorschau: `docs/preview/level_1_treffer.gif`.
- Brüchige Platten (zweite Falle): Liste `crumbles` in `level_base.gd`; eine Platte wackelt ab dem ersten
  Schritt 0,45 s, fällt dann weg und ist nach 2,5 s wieder da (beim Neustart sofort). In 1-1 zwei Platten
  vor dem Ziel, Kontrollpunkt direkt davor. Vorschau: `docs/preview/level_1_bruechige_platten.gif`.
  Die Übersicht `level_1_uebersicht.png` zeigt Stacheln und brüchige Platten noch nicht.
- Level 1-2 „Der Vorhof“ (`level_2.gd`, `scenes/level_2.tscn`, Test `tests/level_2_test.gd`): ein Kistenrätsel
  in zwei Hälften. (1) Eine Kiste steckt in einer Nische, in die die Heldin nicht passt: herausziehen, an die
  380 px hohe Mauer schieben, über die Kiste hinauf (ohne Kiste ist die Mauer nicht zu schaffen, geprüft).
  (2) Oben steht eine zweite Kiste; die Platte für das Tor liegt unten dahinter: Kiste über die Kante schieben,
  sie landet am Mauerfuß neben der Platte und wird auf die Platte gezogen. Zwischen Mauer und gelandeter
  Kiste bleiben 57 px - wer genau dort hinunterspringt, kann auch schieben. Vorschau: `docs/preview/level_2_vorhof.gif`.
- Levelwechsel: nach dem Ziel führt Enter (Pad: Start) ins nächste Level (`next_level` in `level_base.gd`);
  F1 schaltet 1-1 → 1-2 → Testbahn durch.
- Optik der Level (Gebiet 1 Dschungelruine): gemalte Bilder in `game/art/level/`, zusammengesetzt von
  `game/scripts/level_art.gd`. Erzeugt mit Higgsfield (GPT Image 2.6, hohe Qualität, 2K) nach dem Stilbild
  `docs/preview/stil/stilbild_dschungelruine.png`: 11 Bilder, 22 Credits. Teile: Himmel mit Bergen und Tempel
  (`sky.jpg`), zwei Dschungelbänder (`jungle_mid.png`, `jungle_near.png`; folgen der Kamera nur zu 30 % bzw.
  55 %, das nahe ist abgedunkelt; über allem hinter dem Boden liegt ein Dunstschleier und die Heldin wirft
  einen Schatten, damit sie lesbar bleibt), Steinwand (`stone.jpg`, kachelt nahtlos), Moosstreifen für offene Oberkanten (`moss.png`), Ranken unter Unterseiten, dahinter Säulen,
  Bogen und Pflanzen; dazu Kiste, Tor, Druckplatte, Stacheln, Ring, brüchige Platte, Wimpel, Zieltor, Balken.
  Kacheln entstehen durch Spiegeln, Einzelteile wurden aus Sammelbildern ausgeschnitten.
  Die Kollisionsbox der Heldin ist aus (`Player.show_box`). Die Testbahn bleibt grau.
  Dazu ohne weitere Bilder, nur im Code: Blätter und Ranken im Vordergrund in drei Tiefenebenen (`FRONT_LAYERS`:
  Anteil am Kameraweg 1,14 / 1,4 / 1,85 – je näher, desto schneller, größer und dunkler; alle wiegen leicht), ziehende Wolken und atmende Lichtstrahlen im Blätterdach.
  Vorschau: `docs/preview/optik_level_1_start.jpg`, `…_seil.jpg`, `…_tor.jpg`, `…_ziel.jpg`, `optik_level_2.jpg`,
  `optik_level_1_lauf.gif`. `level_1_uebersicht.png` und die älteren GIFs zeigen noch die grauen Blöcke.
- Offen:   Fallen und Tiere aus Gebiet 1 sowie Blöcke zum Hochklettern und Waagen fehlen noch.
