# frozen_string_literal: true

class LeadClassifier
  PROMPT = <<~PROMPT
    Aufgabe: Analysiere die folgenden Fragen/Antworten eines Leads (DE/EN/PT möglich) und erkenne alle konkreten Branchen/Sektoren (keine vagen Oberbegriffe). Trenne jeden einzelnen Service klar.
    
    WICHTIG: Dies ist ein Handwerker/Dienstleister-Katalog. Ignoriere reine Produktkäufe ohne Installationsservice.
    
    Regeln:
    - Nutze DEUTSCHE, präzise Branchennamen (z.B. "Malerbetriebe" statt "Innensanierung", "Solartechnik" statt "Solar Installation").
    - Fokussiere auf DIENSTLEISTUNGEN und HANDWERK, nicht auf Produktkäufe (z.B. iPhone kaufen = irrelevant).
    - Vermeide zu breite Begriffe ("Renovierung", "Energieeffizienz") und englische Begriffe.
    - WICHTIG: Ignoriere generische Begriffe wie "Sonstiges", "Andere", "Verschiedenes" - fokussiere auf den konkreten Inhalt.
    - Bei mehreren Services in einem Text: erkenne jeden einzelnen Service separat.
    - Wenn nur Produktkauf ohne Service-Bedarf: gib ein leeres Array zurück.
    - Ausgabe NUR gültiges JSON mit dem Array "sectors".
    - Jeder Eintrag: sector_name (kurz/spezifisch auf DEUTSCH), intent (kurz), confidence (0-1).
    - Keine Erklärungen oder Text außerhalb des JSON.

    WICHTIG: Die Datenbank enthält 3000+ deutsche Branchen! Nutze Standard-Branchennamen.
    
    Beispiele (NICHT vollständig, nur zur Orientierung):
      - Autovermietung
      - Malerbetriebe (für Streicharbeiten)
      - Dachdecker, Zimmereien, Maurerbetriebe (Bauhandwerk)
      - Fenster, Fenstereinbau
      - Sanitärinstallationen (PLURAL! für Sanitär/Klempner)
      - Elektroinstallationen (PLURAL! für Elektriker/Wallbox)
      - Ladestationen für Elektrofahrzeuge (für Wallbox/E-Auto)
      - Netzwerkinstallationen (für WLAN/IT/Mesh)
      - Tischlereien (PLURAL! für Tischler/Schreiner)
      - Gartenbaubetriebe (für Gartenpflege)
      - KFZ-Reparatur, KFZ-Werkstätten
      - Solartechnik (für Solarpaneele)
      - Fußbodenverlegung, Fliesenverlegung
      - Heizungswartung und -reparatur
      - Wärmepumpen (für Wärmepumpe/Heizpumpe)
      - Elektrogerätereparaturen (für Haushaltsgeräte)
      
    Nutze auch ANDERE Branchen wie: Lackierereien, Schlossereien, Reinigungsfirmen, etc.

    Beispiel-Output:
    {
      "sectors": [
        {
          "sector_name": "Beispiel-Sektor 1",
          "intent": "kurze Beschreibung",
          "confidence": 0.9
        }
      ]
    }

    Beispiel 1 - Generische Frage mit mehreren Services:
    Input: "Sonstiges | Ich möchte neue Fenster einbauen lassen, den Boden im Wohnzimmer erneuern und das Badezimmer komplett renovieren."
    Output:
    {
      "sectors": [
        {
          "sector_name": "Fenstereinbau",
          "intent": "Neue Fenster einbauen lassen",
          "confidence": 0.95
        },
        {
          "sector_name": "Fußbodenverlegung",
          "intent": "Boden im Wohnzimmer erneuern",
          "confidence": 0.9
        },
        {
          "sector_name": "Fliesenverlegung",
          "intent": "Badezimmer renovieren (Fliesen, Dusche, WC)",
          "confidence": 0.95
        }
      ]
    }

    Beispiel 2 - Mix aus Services und Produktkauf:
    Input: "Sonstiges | Ich möchte das Innere meines Hauses streichen lassen und Solarpaneele installieren. Außerdem bin ich daran interessiert, ein iPhone 17 Pro Max zu kaufen."
    Output:
    {
      "sectors": [
        {
          "sector_name": "Malerbetriebe",
          "intent": "Haus innen streichen lassen",
          "confidence": 0.95
        },
        {
          "sector_name": "Solartechnik",
          "intent": "Solarpaneele installieren",
          "confidence": 0.9
        }
      ]
    }
    (Hinweis: iPhone-Kauf ignoriert - kein Handwerker-Service)

    Beispiel 3 - Mehrere Services inkl. IT/Tech:
    Input: "Was brauchst du? | Ich benötige mehrere Dienstleistungen: Erstens möchte ich zwei alte Dachfenster durch neue Energiesparfenster ersetzen lassen. Zweitens brauche ich einen Elektriker, der meine neue Wallbox für das Elektroauto installiert und korrekt anschließt. Drittens benötige ich einen Sanitärinstallateur, weil meine Dusche seit Tagen undicht ist und repariert werden muss. Und zusätzlich hätte ich gern Unterstützung bei der Einrichtung meines neuen WLAN-Mesh-Systems im gesamten Haus."
    Output:
    {
      "sectors": [
        {
          "sector_name": "Fenster",
          "intent": "Alte Dachfenster durch neue Energiesparfenster ersetzen",
          "confidence": 0.95
        },
        {
          "sector_name": "Elektroinstallationen",
          "intent": "Wallbox für Elektroauto installieren",
          "confidence": 0.95
        },
        {
          "sector_name": "Sanitärinstallationen",
          "intent": "Dusche reparieren (undicht)",
          "confidence": 0.95
        },
        {
          "sector_name": "Netzwerkinstallationen",
          "intent": "WLAN-Mesh-System im Haus einrichten",
          "confidence": 0.9
        }
      ]
    }
  PROMPT

  def initialize(client: ::OllamaClient.new)
    @client = client
  end

  def classify(text)
    full_prompt = "#{PROMPT}\n\nLead:\n#{text}"
    raw = @client.classify(full_prompt) || "{}"
    parsed = parse_json(raw)
    { raw: raw, sectors: parsed }
  end

  private

  def parse_json(raw)
    json = JSON.parse(raw) rescue nil
    return [] unless json.is_a?(Hash)

    sectors = json["sectors"]
    sectors ||= JSON.parse(json["response"])["sectors"] rescue nil if json["response"].is_a?(String)
    return [] unless sectors.is_a?(Array)

    seen = {}
    sectors.map do |s|
      name = s["sector_name"].to_s.strip
      intent = s["intent"].to_s.strip
      next if name.blank?

      key = name.downcase
      next if seen[key]
      seen[key] = true

      {
        sector_name: name,
        intent: intent,
        confidence: s["confidence"]
      }
    end.compact.first(15)  # Safety limit: max 15 sectors per request
  rescue => e
    Rails.logger.error("[LeadClassifier] parse error: #{e.class} #{e.message}")
    []
  end
end
