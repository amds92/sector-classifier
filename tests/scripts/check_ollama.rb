# Check if Ollama is running and which model is configured

require_relative 'lib/clients/ollama_client' unless defined?(OllamaClient)

puts "============================================"
puts "Checking Ollama Configuration"
puts "============================================"
puts ""

puts "Configuration:"
puts "  OLLAMA_URL: #{ENV.fetch('OLLAMA_URL', 'http://localhost:11434')}"
puts "  OLLAMA_CLASSIFY_MODEL: #{ENV.fetch('OLLAMA_CLASSIFY_MODEL', 'phi3:medium-128k')}"
puts ""

puts "Testing connection to Ollama..."
begin
  require 'net/http'
  uri = URI("#{ENV.fetch('OLLAMA_URL', 'http://localhost:11434')}/api/tags")
  response = Net::HTTP.get_response(uri)
  
  if response.code == "200"
    puts "✅ Ollama is running!"
    puts ""
    
    data = JSON.parse(response.body)
    if data["models"] && data["models"].any?
      puts "Available models:"
      data["models"].each do |model|
        puts "  - #{model['name']}"
      end
    else
      puts "⚠️  No models found!"
    end
  else
    puts "❌ Ollama returned error: #{response.code}"
  end
rescue Errno::ECONNREFUSED
  puts "❌ Cannot connect to Ollama!"
  puts ""
  puts "Ollama is NOT running. Start it with:"
  puts "  ollama serve"
  puts ""
rescue => e
  puts "❌ Error: #{e.class} - #{e.message}"
end

puts ""
puts "Testing classification..."
begin
  client = OllamaClient.new
  result = client.classify("Test prompt", model: ENV.fetch('OLLAMA_CLASSIFY_MODEL', 'phi3:medium-128k'))
  
  if result && !result.empty?
    puts "✅ Classification works!"
    puts "Response preview: #{result[0..100]}..."
  else
    puts "❌ Classification returned empty!"
    puts "Model may not be available: #{ENV.fetch('OLLAMA_CLASSIFY_MODEL', 'phi3:medium-128k')}"
  end
rescue => e
  puts "❌ Classification error: #{e.class} - #{e.message}"
end

puts ""
puts "============================================"
puts "Troubleshooting:"
puts "============================================"
puts ""
puts "If Ollama is not running:"
puts "  1. Start Ollama: ollama serve"
puts "  2. Pull the model: ollama pull phi3:medium-128k"
puts ""
puts "If model is not available:"
puts "  1. Check available models: ollama list"
puts "  2. Pull required model: ollama pull phi3:medium-128k"
puts "  3. Or set different model: export OLLAMA_CLASSIFY_MODEL=llama2"
puts ""
