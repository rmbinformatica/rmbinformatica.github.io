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
    raise "Invalid service id #{p}" unless html.match?(/name="service_id" value="[a-zA-Z0-9][a-zA-Z0-9_-]{0,127}"/)
    raise "Missing captcha #{p}" unless html.include?(%Q(data-sitekey="#{processor["site_key"]}")) && html.include?(%q(data-action="form_submit"))
    %w[lang form_id service_id service_title website_hp privacy_ack].each { |f| raise "Missing #{f} in #{p}" unless html.include?(%Q(name="#{f}")) }
    raise "Disabled submit #{p}" if html.match?(/<button[^>]+type="submit"[^>]+disabled/)
  else
    raise "Unexpected active submit #{p}" unless html.match?(/<button[^>]+type="submit"[^>]+disabled/)
  end
end
puts "Proposal schemas and #{pages.size} rendered forms validated"

contacts = {
  'contato'=>'pt', 'en/contact/index.html'=>'en', 'es/contacto/index.html'=>'es',
  'it/contatti/index.html'=>'it', 'fr/contact/index.html'=>'fr', 'de/kontakt/index.html'=>'de'
}
contacts.each do |route, lang|
  path = File.join(root, route)
  path += '.html' unless File.file?(path)
  html = File.read(path)
  form = html[/<form\b[^>]*\bdata-contact-form\b[^>]*>.*?<\/form>/m]
  raise "Missing contact form #{route}" unless form
  %w[nome email celular mensagem].each do |field|
    raise "Missing required #{field} in #{route}" unless form.match?(/<(?:input|textarea)[^>]+name="#{field}"[^>]+required/)
  end
  raise "Wrong contact language #{route}" unless form.include?(%Q(name="lang" value="#{lang}"))
  raise "Exposed mailto in #{route}" if html.match?(/href=["']mailto:/i)
  raise "Missing support button #{route}" unless html.match?(/<a[^>]+class="rmb-button"[^>]+href="https:\/\/suporte\.rmbinformatica\.net"/)
  raise "Missing services button #{route}" unless html.match?(/<a[^>]+class="rmb-button"[^>]+href="[^"]+#services"/)
  raise "Wrong general contact service #{route}" unless form.include?('name="service_id" value="contato-geral"')
  raise "Wrong form id #{route}" unless form.include?('name="form_id" value="contact"')
  if processor['enabled']
    raise "Missing contact endpoint #{route}" unless form.include?(%Q(action="#{processor['endpoint']}")) && form.include?('data-rmb-form') && form.include?('method="post"')
    raise "Missing contact CAPTCHA #{route}" unless form.include?(%Q(data-sitekey="#{processor['site_key']}")) && form.include?('data-action="form_submit"')
    %w[website_hp privacy_ack].each { |field| raise "Missing #{field} in #{route}" unless form.include?(%Q(name="#{field}")) }
    raise "Disabled contact submit #{route}" if form.match?(/<button[^>]+type="submit"[^>]+disabled/)
    raise "Missing shared JS #{route}" unless html.include?('/assets/js/form-processor.js')
  else
    raise "Unexpected active contact #{route}" unless form.match?(/<button[^>]+type="submit"[^>]+disabled/)
  end
end
puts "All six contact forms validated"
