require 'yaml'
root = ARGV.fetch(0)
langs = %w[pt-BR en es it fr de]
forms = YAML.safe_load(File.read('_data/proposal_forms.yml'))
ui = YAML.safe_load(File.read('_data/proposal_ui.yml'))
processor = YAML.safe_load(File.read('_data/form_processor.yml'))
def translations!(labels, langs)
  raise "Missing translation #{labels.inspect}" unless labels.is_a?(Hash) && langs.all? { |l| labels[l].is_a?(String) && !labels[l].strip.empty? }
end
ui.each_value { |labels| translations!(labels, langs) }
forms.each do |id, fields|
  raise "Duplicate field #{id}" unless fields.map { |f| f['id'] }.uniq.size == fields.size
  fields.each do |f|
    translations!(f['label'], langs)
    (f['options'] || []).each { |o| translations!(o['label'], langs) }
    raise "Duplicate option #{id}" unless (f['options'] || []).map { |o| o['value'] }.uniq.size == (f['options'] || []).size
  end
end
pages = Dir.glob("#{root}/**/*").select { |p| File.file?(p) && (p.end_with?('.html') || File.extname(p).empty?) && File.read(p).include?('data-proposal-form=') }
raise "Expected at least five rendered forms" if pages.size < 5
pages.each do |p|
  html = File.read(p)
  %w[nome email celular].each { |f| raise "Missing required #{f} in #{p}" unless html.match?(/<input[^>]+name="#{f}"[^>]+required/) }
  if processor["enabled"]
    raise "Missing endpoint #{p}" unless html.include?(%Q(action="#{processor["endpoint"]}")) && html.include?("data-rmb-form")
    raise "Missing captcha #{p}" unless html.include?(%Q(data-sitekey="#{processor["site_key"]}")) && html.include?(%q(data-action="form_submit"))
    %w[lang form_id website_hp privacy_ack].each { |f| raise "Missing #{f} in #{p}" unless html.include?(%Q(name="#{f}")) }
    raise "Disabled submit #{p}" if html.match?(/<button[^>]+type="submit"[^>]+disabled/)
  else
    raise "Unexpected active submit #{p}" unless html.match?(/<button[^>]+type="submit"[^>]+disabled/)
  end
end
puts "Proposal schemas and #{pages.size} rendered forms validated"
