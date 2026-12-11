# Spielplan – Arbeitstitel „Siderunner“

Stand: erster Entwurf. Alle Punkte unter „Empfehlung“ sind Vorschläge und noch nicht entschieden.

## 1. Idee in einem Satz

Ein handgemaltes 2D-Jump-’n’-Run, in dem eine Abenteurerin mit Kletterseil und Wurfhaken
durch versunkene Tempelanlagen läuft, klettert und schwingt.

Stilvorlage: `concept/heroine_concept_01.png`.

## 2. Spielkonzept (Empfehlung)

| Punkt | Empfehlung | Warum |
|---|---|---|
| Spieltyp | Klassisches Jump ’n’ Run mit freier Steuerung, kein Auto-Runner | Passt zum Erkunden von Ruinen, verkauft sich auf Steam besser als ein reiner Runner |
| Kernbewegung | Laufen, Springen, Kanten greifen und hochziehen, Rutschen, Wandsprung | Bewegung ist der Spaß des Spiels und muss sich zuerst gut anfühlen |
| Besonderheit | Wurfhaken: an Ankerpunkten einhaken und schwingen | Eigenes Merkmal, grenzt das Spiel von Vorbildern ab |
| Gefahren | Fallen (Stacheln, Pfeile, einstürzende Böden), wenige Gegner, kleine Schalterrätsel | Wenig Kampf heißt wenig Animationsaufwand |
| Kampf | Kein Schusswaffenkampf; Gegnern ausweichen oder sie mit der Umgebung ausschalten | Spart viele Animationen und hält Abstand zu Tomb Raider |
| Aufbau | 3 Gebiete (Dschungelruine, Höhlen und Wasser, Tempelinneres) mit je 4 Leveln | Überschaubar, aber abwechslungsreich |
| Umfang | 2–3 Stunden Spielzeit, Sammelobjekte und Bestzeiten für Wiederspielwert | Realistisch für ein erstes Steam-Spiel |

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
| M5 | Inhalte | Alle 12 Level, Fallen, Gegner, Sammelobjekte |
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
- **Umfang:** 12 Level sind viel. Notfalls auf 2 Gebiete mit 8 Leveln kürzen.

## 8. Offene Entscheidungen

1. Name der Heldin und Titel des Spiels.
2. Passt das Spielkonzept aus Abschnitt 2 (Jump ’n’ Run mit Wurfhaken, wenig Kampf)?
3. Passt der Umfang (3 Gebiete, 12 Level, 2–3 Stunden)?
4. Gliederpuppe in Godot als Weg für die Figur, oder lieber 3D mit Blender?
