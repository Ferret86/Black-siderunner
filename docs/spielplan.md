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
| Aufbau | 4 Gebiete mit je 4–5 Leveln, jedes Gebiet bringt ein neues Werkzeug | Neue Mechaniken kommen nach und nach, siehe Abschnitt 2a |
| Umfang | 3–5 Stunden Spielzeit | Entschieden; setzt voraus, dass die Welt sinnvoll gefüllt ist |

## 2a. Mechaniken nach und nach

| Gebiet | Neues Werkzeug | Neue Rätsel- und Fallenelemente |
|---|---|---|
| 1 Dschungelruine | Laufen, Springen, Kanten greifen | Druckplatten, schiebbare Blöcke, einstürzende Böden, Pfeilfallen |
| 2 Höhlen und Wasser | Wurfhaken zum Schwingen | Wasserstand per Hebel ändern, Tauchen mit Atemvorrat, Strömungen |
| 3 Tempelinneres | Wandsprung und Rutschen | Lichtstrahlen mit Spiegeln lenken, drehbare Räume, Türen mit Zeitlimit |
| 4 Sturmheiligtum | Wurfhaken zieht Objekte, Seilrutschen | Windböen, bewegliche Plattformen, Kombination aller Mechaniken |

Regeln gegen Wiederholung:

- Jedes Level führt entweder ein neues Element ein oder kombiniert zwei bekannte auf neue Art.
- Kein Rätseltyp kommt öfter als dreimal vor, ohne dass sich etwas daran ändert.
- Neue Elemente werden erst gefahrlos gezeigt, dann unter Druck abgefragt.

So wird die Welt gefüllt:

- Relikte als Sammelobjekte mit kurzen Texten zur Geschichte des Ortes.
- Versteckte Kammern, die erst mit späteren Werkzeugen erreichbar sind.
- Pro Gebiet eine freiwillige Prüfungskammer mit einem größeren Rätsel.
- Ein Tagebuch, das Funde und Skizzen der Heldin sammelt.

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

Noch offen:

1. Name der Heldin und Titel des Spiels.
2. Passt das Spielkonzept aus Abschnitt 2 (Jump ’n’ Run mit Wurfhaken, wenig Kampf)?
