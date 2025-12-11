# frozen_string_literal: true

class LeadClassifier
  PROMPT = <<~PROMPT
    Aufgabe: Analysiere die folgenden Fragen/Antworten eines Leads (DE/EN/PT möglich) und erkenne bis zu 3 konkrete Branchen/Sektoren (keine vagen Oberbegriffe).
    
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

    Beispiele guter sector_name (deutsche Fachbegriffe):
      - Autovermietung
      - Malerbetriebe (für Streicharbeiten)
      - Fenstereinbau, Türeinbau
      - Sanitärinstallation
      - Elektrikerarbeiten
      - Schreinerei
      - Gebäudereinigung
      - Gartenpflege
      - KFZ-Reparatur
      - Solartechnik (für Solarpaneele)
      - Fußbodenverlegung
      - Fliesenverlegung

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
    end.compact.first(3)
  rescue => e
    Rails.logger.error("[LeadClassifier] parse error: #{e.class} #{e.message}")
    []
  end
end
