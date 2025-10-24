module ClipsHelper
  def url_for_file(file_path)
    if file_path && File.exist?(file_path)
      # Usar o caminho relativo para servir via Rails
      "/downloads/#{File.basename(file_path)}"
    else
      Rails.logger.warn "⚠️ Arquivo não encontrado: #{file_path}"
      ""
    end
  end
end
