namespace :embeddings do
  require Rails.root.join("lib/clients/ollama_client")

  desc "Rebuild embeddings (lightweight) for industries (optionally by project). Usage: rake embeddings:rebuild[project_id]"
  task :rebuild, [:project_id] => :environment do |_, args|
    project_id = args[:project_id]
    scope = project_id ? Project.find(project_id).industries : Industry.all
    embedder = Classifier::EmbeddingGenerator.new
    batch = 1000
    total = 0

    scope.in_batches(of: batch) do |batch_scope|
      records = batch_scope.to_a
      records.each do |industry|
        industry.update_column(:embedding, embedder.embed([industry.name, industry.description, industry.code, industry.category, industry.search_terms].compact.join(" ")))
      end
      total += records.size
      puts "Updated #{total} lightweight embeddings..."
    end

    puts "Done. Total=#{total}"
  end

  desc "Generate embeddings via Ollama and store in industry_embeddings (optionally by project). Usage: rake embeddings:regenerate_in_db[project_id]"
  task :regenerate_in_db, [:project_id] => :environment do |_, args|
    project_id = args[:project_id]
    scope = project_id ? Project.find(project_id).industries : Industry.all
    client = OllamaClient.new
    IndustryEmbedding.delete_all if project_id.nil?

    total = 0
    logged = 0
    scope.find_each do |industry|
      text_parts = [
        industry.name,
        industry.code,
        industry.category,
        industry.description,
        industry.external_id,
        Array(industry.search_terms).join(" ")
      ].compact.map(&:to_s).reject(&:blank?)
      text = text_parts.join(" | ")
      truncated_term = text[0, 1000]
      embedding = client.embed(text)
      next unless embedding.is_a?(Array)

      IndustryEmbedding.create!(
        industry: industry,
        term: truncated_term,
        embedding: embedding,
        industry_name: industry.name,
        category: industry.category
      )
      total += 1
      if (total % 50).zero?
        logged += 50
        puts "Processed #{logged} embeddings..." 
      end
    end
    puts "✅ Total embeddings created: #{total}"
  end

  desc "Reindex industry_embeddings into Elasticsearch"
  task reindex_elasticsearch: :environment do
    require "elasticsearch/model"
    puts "🧹 Deleting Elasticsearch index if it exists..."
    IndustryEmbedding.__elasticsearch__.delete_index! rescue nil

    puts "📦 Creating Elasticsearch index..."
    IndustryEmbedding.__elasticsearch__.client.indices.create(
      index: IndustryEmbedding.index_name,
      body: IndustryEmbedding.settings.to_hash
    )

    puts "📤 Importing IndustryEmbeddings into Elasticsearch..."
    IndustryEmbedding.import force: true
    puts "✅ Elasticsearch reindex complete."
  end

  desc "Regenerate embeddings via Ollama and reindex into Elasticsearch"
  task :refresh_all, [:project_id] => :environment do |_, args|
    Rake::Task["embeddings:regenerate_in_db"].reenable
    Rake::Task["embeddings:regenerate_in_db"].invoke(args[:project_id])
    Rake::Task["embeddings:reindex_elasticsearch"].invoke
  end
end
