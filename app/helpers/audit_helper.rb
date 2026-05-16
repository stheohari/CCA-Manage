

module AuditHelper
  def humanise_effect(effect_key)
    exceptions = %w(cca url mee)
    titleized = effect_key.titleize

    exceptions.each do |ext|
      titleized.gsub!(/\b#{ext}\b/i, ext.upcase)
    end
    titleized
  end

end
