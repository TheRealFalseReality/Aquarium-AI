# Aquarium AI – Benutzerhandbuch

Willkommen bei **Aquarium AI**! Dieses Handbuch erklärt jedes Werkzeug in der App und
wie Sie es optimal nutzen können.

---

## Inhaltsverzeichnis

1. [Erste Schritte – AI-API-Schlüssel](#erste-schritte--ai-api-schlüssel)
2. [Tankverwaltung](#tankverwaltung)
3. [AI-Kompatibilitäts-Tool](#ai-kompatibilitäts-tool)
4. [AI-Chatbot](#ai-chatbot)
5. [Foto-Analysator](#foto-analysator)
6. [Wasserparameter-Analyse](#wasserparameter-analyse)
7. [Fisch-Info-Suche](#fisch-info-suche)
8. [Automatisierungsskript-Generator](#automatisierungsskript-generator)
9. [AI-Besatz-Assistent](#ai-besatz-assistent)
10. [Aquarium-Rechner](#aquarium-rechner)
11. [Parameter-Logger](#parameter-logger)
12. [Dosierungs-Logger](#dosierungs-logger)
13. [Analyse-Historie](#analyse-historie)
14. [Community](#community)
15. [Einstellungen & Erscheinungsbild](#einstellungen--erscheinungsbild)
16. [Navigation](#navigation)

---

## Navigation

Die schwebende untere Leiste auf Smartphones und die seitliche Leiste auf
breiten Bildschirmen bieten fünf Ziele. Meine Aquarien steht immer an erster
Stelle und Start in der Mitte. Standardmäßig öffnet sich Start. Das ausgewählte Ziel wird
hervorgehoben. Gespeicherte Aquarien stehen auf Start unter Begrüßung und
Erinnerungen.
Dein Profil erreichst du über das Kontosymbol in Community.

Öffne das Drei-Punkte-Menü und wähle **Darstellung**, dann unter **Layout-Anpassung**
die Option **Untere Navigation anpassen**. Ein bereits gewähltes Ziel tauscht
die Positionen. **Standard wiederherstellen** stellt das Standardlayout wieder her. Bereits
angepasste Positionen bleiben erhalten.
Das Menü bietet immer **Einstellungen** und **Tools & Ressourcen**, auch wenn
sie nicht in der Navigationsleiste stehen.

Unter **Einstellungen → Startbildschirm** wählst du unabhängig von der Navigation
eine Seite oder ein Tool für den App-Start. Bei deaktivierter KI öffnet sich
stattdessen Start. Der KI-Chat ist über Start oder Tools erreichbar. Hinweise
zu neuen Versionen erscheinen oberhalb der Navigation.

Tools & Ressourcen enthält weitere Werkzeuge und Anleitungen. Bisherige
Founder-Anpassungen der Seitenleiste bestimmen dort weiterhin Reihenfolge und
Sichtbarkeit der entsprechenden Einträge.

---

## Erste Schritte – AI-API-Schlüssel

Die meisten KI-gestützten Tools benötigen einen API-Schlüssel von einem unterstützten
Anbieter.

**Kostenlose Stufe (kein Schlüssel erforderlich):**

Aquarium AI enthält eine begrenzte kostenlose Stufe, die von einem integrierten
Entwicklerschlüssel betrieben wird. Diese Stufe unterstützt eine kleine Anzahl von
Anfragen pro Tag mit einem kürzeren Chat-Verlaufsfenster. Sie kann jederzeit reduziert
oder deaktiviert werden.

**Eigenen Schlüssel verwenden (empfohlen):**

Für unbegrenzten Zugriff fügen Sie Ihren eigenen API-Schlüssel unter
**Einstellungen → AI-API-Schlüssel** hinzu. Unterstützte Anbieter:

| Anbieter | Wo man einen Schlüssel bekommt |
| -------- | ------------------------------ |
| **Groq** (Standard) | [console.groq.com](https://console.groq.com) |
| **Google Gemini** | [aistudio.google.com](https://aistudio.google.com) |
| **OpenAI (ChatGPT)** | [platform.openai.com](https://platform.openai.com) |

Sie können den aktiven KI-Anbieter jederzeit unter **Einstellungen → AI-Anbieter**
wechseln.

---

## Tankverwaltung

**Route:** Tools & Ressourcen → *Tankverwaltung*

Die Tankverwaltung ist die zentrale Anlaufstelle für die Verfolgung Ihrer Aquarien.

Auf der Startseite steht „Meine Aquarien“ vor Aktionen und Werkzeugkarten. Tippen
Sie darauf, um die Tankverwaltung zu öffnen oder Ihr erstes Aquarium anzulegen.

### Einen Tank erstellen

1. Tippen Sie auf die **+**-Schaltfläche (unten rechts).
2. Geben Sie **Name** ein, wählen Sie den Basis-**Typ** (Süßwasser / Meerwasser) und
   tragen Sie das **Volumen** (Gallonen oder Liter) ein.
3. Optional können Sie ein **spezialisiertes Setup** wie Gesellschaftsbecken,
   Bepflanzt, Schwarzwasser, Buntbarschbecken, Nur Fische, FOWLR, Riff,
   Räuberbecken, Quarantäne und mehr auswählen.
4. Sie können auch **Benutzerdefiniert** wählen und einen eigenen Aquarientyp plus
   **KI-Aquariumhinweise** eingeben, damit Empfehlungen besser zu Ihrem Setup passen.
5. Optional: **Beschreibung**, Fotos und weitere Tankdetails hinzufügen und dann auf
   **Speichern** tippen.

### Tank-Karten

Jede Karte zeigt:

- Tank-Foto / Bannerbild
- Name, Typ und Volumen
- Bewohnerzahl und Harmoniebewertung
- Schnellzugriff-Schaltflächen (Bewohner hinzufügen, Parameter-Log, Dosierungs-Log,
  AI-Analyse)
- Kartenmenü-Tools, einschließlich **Wasserwechsel-Volumenrechner** (standardmäßig 20 %; der Prozentsatz kann angepasst werden, um zu ersetzende Gallonen/Liter zu sehen)

### Sortieren & Filtern

Verwenden Sie die **Sortier-/Filter**-Schaltfläche (oben rechts), um Tanks nach Name,
Typ, Größe oder Datum zu sortieren und nach Tank-Typ oder Tags zu filtern.

### Tank-Tags

Weisen Sie Tanks farbige **Tags** zur einfachen Gruppierung zu. Tippen Sie auf einen
Tag-Chip, um die Liste zu filtern. Verwalten Sie Ihre globale Tag-Bibliothek unter
**Einstellungen → Arten-Tags**.

### Tank-Details

Tippen Sie auf eine Tank-Karte, um deren Details zu öffnen, in Tabs organisiert:

- **Übersicht** – Tank-Informationen bearbeiten, Harmoniebewertung anzeigen
- **Bewohner** – Fische und andere Bewohner verwalten
- **Parameter** – Wasserparameter-Log und -Diagramme
- **Dosierung** – Behandlungs-/Ergänzungsprotokoll
- **Aktivität** – Aktuelle Ereignisse

Wenn ein Bewohner stirbt, öffnen Sie dessen Detailansicht und verwenden Sie
**Tod erfassen**, um ihn in die Gedenkliste des Tanks zu verschieben, ohne Foto,
Notizen oder Daten zu verlieren.

### AI-Tools aus einem Tank

Von einer Tank-Karte oder deren Detailansicht können Sie AI-Tools starten, die mit
Ihren Tank-Daten vorgeladen sind:

- **AI-Kompatibilitätsprüfung** – Alle aktuellen Bewohner analysieren
- **Besatzempfehlungen** – AI-Vorschläge für neue Ergänzungen erhalten
- **Fotoanalyse** – Ein Tank-Foto analysieren

### Sicherung & Wiederherstellung

Verwenden Sie **Einstellungen → Sicherung / Wiederherstellung**, um alle Tank-Daten zu exportieren und zu importieren.

#### Lokale Sicherung & Wiederherstellung

Speichern Sie eine vollständige JSON-Sicherungsdatei auf Ihrem Gerät und stellen Sie sie auf einem beliebigen Gerät wieder her. Sicherungen enthalten auch spezialisierte Tanktypen und benutzerdefinierte KI-Hinweise.

#### Cloud-Sicherung & Wiederherstellung *(Gründer-Aquarianer auf Mobil/Desktop; alle Nutzer im Web)*

Speichern Sie Ihre Daten sicher in der Cloud, verknüpft mit Ihrem Konto. Erfordert eine Anmeldung. Auf Mobil/Desktop ist dafür der **Gründer-Aquarianer**-Status erforderlich; im Web steht es allen angemeldeten Nutzern zur Verfügung. Jederzeit aus der Cloud wiederherstellen — ideal beim Gerätewechsel ohne Dateiverwaltung.

---

## AI-Kompatibilitäts-Tool

**Route:** Tools & Ressourcen → *AI-Kompatibilitäts-Tool*
**Erfordert:** API-Schlüssel oder kostenlose Stufe

Das Kompatibilitäts-Tool ermöglicht es Ihnen, Arten aus einer Datenbank mit über 69
Süß- und Meerwasserfischarten auszuwählen und einen detaillierten AI-Bericht zu
erstellen.

### Verwendung

1. Wählen Sie den Tab **Süßwasser** oder **Meerwasser**.
2. Durchsuchen oder **suchen** Sie die Fischliste. Verwenden Sie den Riffverträglich-Filter
   für Meerwasser-Tanks.
3. **Tippen Sie auf Fischkarten**, um die zu prüfenden Arten auszuwählen (ausgewählte
   Karten zeigen ein Häkchen).
4. Tippen Sie auf **Kompatibilität prüfen**, um den AI-Bericht zu erstellen.

### Den Bericht lesen

Der Bericht enthält:

- **Gesamtkompatibilitätsbewertung** mit Harmoniepunktzahl
- **Artspezifische Pflegehinweise** (pH, Temperatur, Aggressivität)
- **Mögliche Konfliktwarnungen**
- **Empfohlene Tankgröße** für die ausgewählte Gruppe

---

## AI-Chatbot

**Route:** Tools & Ressourcen → *AI-Chatbot*
**Erfordert:** API-Schlüssel oder kostenlose Stufe

Der Chatbot ist ein universeller Aquarium-Assistent. Fragen Sie alles über Fischpflege,
Wasserchemie, Krankheitserkennung, Ausrüstung und mehr.

### Integrierte AI-Tool-Chips

Am oberen Rand des Chat-Bildschirms finden Sie Schnellstart-Chips für spezialisierte
AI-Tools:

- **Foto-Analysator** – Ohne den Chat zu verlassen starten
- **Wasserparameter-Analyse**
- **Fisch-Info**
- **Automatisierungsskript-Generator**

### Chat-Tipps

- Unterhaltungen bleiben jetzt über App-Sitzungen hinweg erhalten.
- Verwenden Sie das Menü **Unterhaltungen** oben rechts, um benannte Unterhaltungen zu
  erstellen.
- Sie können jede Unterhaltung optional einem bestimmten Aquarium zuordnen und später
  im Unterhaltungs-Manager filtern und laden.
- Tippen Sie auf das **Teilen**-Symbol bei einer Antwort, um den Text zu teilen oder
  zu kopieren.
- Erstellen Sie über das Menü eine **neue Unterhaltung**, wenn Sie neu starten möchten.

---

## Foto-Analysator

**Route:** AI-Chatbot → *Foto-Analysator-Chip* oder Tools & Ressourcen → *Foto-Analysator*

**Erfordert:** API-Schlüssel oder kostenlose Stufe (Gemini oder OpenAI für beste
Ergebnisse)

Analysieren Sie Aquariumfotos, um Fische zu identifizieren, Krankheiten zu erkennen,
die Wasserklarheit zu beurteilen und Empfehlungen zu erhalten.

### Verwendung

1. Tippen Sie auf **Aus Galerie wählen** oder **Foto aufnehmen**.
2. (Optional) Fügen Sie eine Notiz hinzu, die beschreibt, wonach Sie suchen (z. B.
   "Ist das Ich?").
3. Tippen Sie auf **Foto analysieren**.
4. Der Ergebnisbildschirm zeigt die Erkenntnisse der KI mit empfohlenen Maßnahmen.

---

## Wasserparameter-Analyse

**Route:** AI-Chatbot → *Wasserparameter-Analyse-Chip*
**Erfordert:** API-Schlüssel oder kostenlose Stufe

Geben Sie Ihre aktuellen Wasserparameter ein und erhalten Sie eine AI-Interpretation
mit gezielten Ratschlägen.

### Eingaben

- **Tank-Typ** (Süßwasser / Meerwasser)
- **pH-Wert**
- **Temperatur** (°F oder °C)
- **Salzgehalt / spezifisches Gewicht** (nur Meerwasser)
- **Zusätzliche Notizen** (Ammoniak, Nitrit, Nitrat, KH usw.)

Die KI markiert Werte außerhalb gesunder Bereiche und schlägt Korrekturmaßnahmen vor.

---

## Fisch-Info-Suche

**Route:** AI-Chatbot → *Fisch-Info-Chip*
**Erfordert:** API-Schlüssel oder kostenlose Stufe

Erhalten Sie ein umfassendes Pflegeblatt für jede Fischart.

### Verwendung

1. Geben Sie einen oder mehrere Artnamen ein (Trivial- oder Wissenschaftsname).
2. Geben Sie optional Ihre Tankgröße für größengerechte Ratschläge ein.
3. Tippen Sie auf **Info abrufen**.

Das Ergebnis enthält:

- Trivial- und Wissenschaftsnamen
- Natürlicher Lebensraum und Herkunft
- Temperatur-, pH- und Wasserhärteanforderungen
- Ernährungs- und Fütterungshinweise
- Kompatible Tankpartner
- Wissenswertes

---

## Automatisierungsskript-Generator

**Route:** AI-Chatbot → *Automatisierungsskript-Chip*
**Erfordert:** API-Schlüssel oder kostenlose Stufe

Erstellen Sie Automatisierungsskripte für Aquariumcontroller (z. B. Apex, GHL, Hydros).

### Verwendung

1. Beschreiben Sie die gewünschte Automatisierung in einfacher Sprache (z. B.
   "Sumpfpumpe um 8 Uhr einschalten, um 22 Uhr ausschalten und Alarm auslösen, wenn
   der pH-Wert unter 7,8 fällt").
2. Tippen Sie auf **Skript generieren**.
3. Das Ergebnis zeigt ein einsatzbereites Skript mit erklärenden Kommentaren.

---

## AI-Besatz-Assistent

**Route:** Tools & Ressourcen → *AI-Besatz-Assistent*
**Erfordert:** API-Schlüssel oder kostenlose Stufe

Erhalten Sie personalisierte Besatzempfehlungen für einen neuen oder bestehenden Tank.

### Verwendung

1. Wählen Sie **Süßwasser** oder **Meerwasser**.
2. Geben Sie Ihre **Tankgröße** ein (optional, verbessert aber die Genauigkeit).
3. (Optional) Wählen Sie Fische, die Sie bereits haben oder haben möchten, mit dem
   **Artenauswähler** aus.
4. Fügen Sie beliebige zusätzliche Notizen hinzu (Biotop-Präferenz, Erfahrungsgrad
   usw.).
5. Tippen Sie auf **Empfehlungen erhalten**.

Der Bericht listet geeignete Arten mit einem kurzen Pflegehinweis für jede auf,
sowie Anleitung zur Besatzdichte.

---

## Aquarium-Rechner

**Route:** Tools & Ressourcen → *Rechner*

Eine Reihe von Offline-Sofortrechner – kein API-Schlüssel erforderlich.

| Rechner | Was er berechnet |
| ------- | ---------------- |
| **Salinität** | Konvertiert zwischen PPT, PSU und spezifischem Gewicht |
| **CO₂** | Schätzt gelöstes CO₂ aus pH und KH |
| **Alkalinität** | Konvertiert zwischen dKH, meq/L und ppm |
| **Temperatur** | Konvertiert zwischen °F und °C |

### Tankvolumen-Rechner

**Route:** Tools & Ressourcen → *Tankvolumen-Rechner*

Berechnen Sie das Wasservolumen von rechteckigen, zylindrischen oder sechseckigen
Tanks anhand innerer Abmessungen.

---

## Parameter-Logger

**Route:** Tank-Details → Registerkarte *Parameter*

(Auch über die Schnellzugriffs-Schaltfläche der Tank-Karte zugänglich)

Verfolgen Sie die Wasserqualität im Laufe der Zeit mit Diagrammen und Protokollen.

### Eine Messung aufzeichnen

1. Tippen Sie auf **+ Parameter hinzufügen**.
2. Wählen Sie den Parametertyp (pH, Ammoniak, Nitrit, Nitrat, Temperatur, Salzgehalt,
   KH usw.) oder geben Sie einen benutzerdefinierten Namen ein.
3. Geben Sie den Wert und die Einheit ein.
4. Tippen Sie auf **Speichern**.

### Eigene Bereiche und benutzerdefinierte Parameter

Verwenden Sie **Parameterbereiche verwalten** (Regler-Symbol oben rechts im
Parameter-Logger), um:

- tankspezifische **Mindest-/Höchstgrenzen** für integrierte Parameter festzulegen,
- wiederverwendbare **benutzerdefinierte Parameter** anzulegen (z. B. Eisen, Kupfer,
  Strontium),
- eine bevorzugte Standardeinheit pro Parameter festzulegen.

Wenn eigene Grenzen gesetzt sind, verwenden Warnungen diese Tank-Grenzen statt
der integrierten Standardbereiche.

### Diagramme

Tippen Sie auf den **Erweitern**-Pfeil einer Parametergruppe, um ein Zeitreihendiagramm
anzuzeigen. Nützlich zum Erkennen von Trends und zur Validierung der Auswirkungen von
Wasserwechseln.

### Proaktive KI-Trendwarnungen

Wenn in den letzten Messwerten ein risikoreiches Muster erkannt wird, zeigt der
Parameter-Logger jetzt oben eine Karte mit **KI-Trendwarnungen**. Wenn z. B.
Nitrat über mehrere Tage weiter ansteigt, empfiehlt die App proaktiv, einen
Wasserwechsel in Betracht zu ziehen.

---

## Dosierungs-Logger

**Route:** Tank-Details → Registerkarte *Dosierung*

(Auch über die Schnellzugriffs-Schaltfläche der Tank-Karte zugänglich)

Führen Sie ein Protokoll über Behandlungen, Ergänzungen und Zusätze.

### Einen Eintrag hinzufügen

1. Tippen Sie auf **+ Dosierungseintrag hinzufügen**.
2. Geben Sie Produktname, Dosiermenge und Einheit ein.
3. Optional Notizen hinzufügen (Grund, Chargennummer usw.).
4. Tippen Sie auf **Speichern**.

Einträge werden nach Produkt gruppiert, um wiederkehrende Behandlungen einfach
nachzuverfolgen.

---

## Analyse-Historie

**Route:** Tools & Ressourcen → *Analyse-Historie*

Jedes AI-Ergebnis (Kompatibilitätsbericht, Besatzempfehlung, Wasserparameter-Analyse,
Fisch-Info, Fotoanalyse) wird hier automatisch gespeichert.

- **Favoriten** durch Tippen auf das Stern-Symbol markieren.
- **Wiedergabe** beliebiger Ergebnisse in voller Länge.
- **Löschen** einzelner Einträge oder der gesamten Historie.

---

## Community

**Route:** Tools & Ressourcen → *Community*

Beiträge anderer Aquarium AI-Benutzer durchsuchen und teilen. Anmelden (anonym oder
mit Google/Facebook), um Beiträge zu verfassen, zu kommentieren, zu reagieren und
eigene Kommentare nach dem Veröffentlichen zu bearbeiten oder zu löschen.

### Beitragstypen

- **Allgemein** – Offene Diskussion
- **Frage** – Die Community fragen
- **Präsentation** – Ihren Tank zeigen
- **Tipps** – Wissen teilen

### Anmelden

Tippen Sie auf **Anmelden** am oberen Rand des Community-Bildschirms. Sie können
Google, Facebook oder anonym bleiben verwenden. Anonyme Konten können später unter
**Profil** auf ein benanntes Konto aktualisiert werden.

### Community-Interaktionsbenachrichtigungen

Wenn Benachrichtigungen auf Ihrem Gerät aktiviert sind, sendet Aquarium AI lokale
Push-ähnliche Hinweise, wenn jemand Ihren Community-Beitrag **liked**,
**speichert** oder **kommentiert**.

---

## Einstellungen & Erscheinungsbild

**Route:** Tools & Ressourcen → *Einstellungen*

| Einstellung | Beschreibung |
| ----------- | ------------ |
| **AI-Anbieter** | Zwischen Groq, Gemini und OpenAI wählen |
| **AI-API-Schlüssel** | Persönliche API-Schlüssel speichern |
| **Empfohlene Modelle** | Aufklappbarer Tipp-Bereich mit empfohlenen Modellnamen für Gemini, Groq und OpenAI |
| **Chat-Verlaufslimit** | Anzahl der vorherigen Nachrichten, die mit jeder Anfrage gesendet werden |
| **Tank-Anzeige** | Fotos, Metriken, Bewohner, Notizen usw. ein-/ausblenden |
| **Sicherung / Wiederherstellung** | Alle Tank-Daten exportieren und importieren; Cloud-Sicherung/-Wiederherstellung ist auf Mobil/Desktop für Gründer-Aquarianer und im Web für alle angemeldeten Nutzer verfügbar |
| **Automatisches Cloud-Backup** | Automatisch nach einem Zeitplan ein Cloud-Backup hochladen (nur Gründer-Aquarianer – siehe unten) |
| **Benachrichtigungen** | Erinnerungen für Wasserwechsel, Fütterung usw. planen |

### Automatisches Cloud-Backup

**Voraussetzungen:** Gründer-Aquarianer-Status + bei Firebase angemeldet

Wenn aktiviert, lädt die App beim Start automatisch ein Cloud-Backup hoch, sofern das konfigurierte Intervall seit dem letzten erfolgreichen Backup abgelaufen ist.

**Einstellungen:**

| Einstellung | Optionen | Beschreibung |
| ----------- | -------- | ------------ |
| **Automatisches Cloud-Backup** | Ein / Aus | Automatische geplante Backups aktivieren oder deaktivieren |
| **Backup-Häufigkeit** | Täglich / Wöchentlich (Standard) / Monatlich | Wie oft ein neues Backup hochgeladen wird |
| **Letztes automatisches Cloud-Backup** | Zeitstempel | Wann das letzte automatische Backup abgeschlossen wurde |

**So funktioniert es:**

1. Bei jedem App-Start prüft der Scheduler, ob das konfigurierte Intervall seit dem letzten erfolgreichen Backup abgelaufen ist.
2. Wenn ein Backup fällig ist und der Benutzer als Gründer-Aquarianer angemeldet ist, wird es automatisch in die Cloud hochgeladen.
3. Der Zeitstempel „Letztes automatisches Backup" wird nur bei Erfolg aktualisiert; ein fehlgeschlagener Versuch wird beim nächsten Start erneut versucht.

### Erscheinungsbild

**Route:** Tools & Ressourcen → *Erscheinungsbild* (oder Einstellungen → Erscheinungsbild)

- Aus **15 Farbthemen** wählen, einschließlich Material You (dynamische Farbe aus
  Ihrem Hintergrundbild)
- Benutzerdefinierte Ausgangsfarbe mit dem Farbwähler auswählen
- **Schriftfamilie** wählen (Poppins, Karla, Noto Sans)
- **Hell / Dunkel / System**-Modus umschalten

---

*Für Entwicklerdokumentation, Beitragsleitfäden und Übersetzungshilfe siehe die anderen
Dokumente im Informationsbereich.*
