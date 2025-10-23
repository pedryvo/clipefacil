class DownloadsController < ApplicationController
  def show
    filename = params[:filename]
    
    # Validar o nome do arquivo para evitar path traversal
    if filename.include?('/') || filename.include?('\\')
      render plain: 'Invalid filename', status: :bad_request
      return
    end
    
    # Procurar o arquivo em tmp/downloads
    file_path = File.join(Rails.root, 'tmp', 'downloads', filename)
    
    # Verificar se o arquivo existe e está no diretório permitido
    unless File.exist?(file_path) && File.expand_path(file_path).start_with?(File.expand_path(File.join(Rails.root, 'tmp', 'downloads')))
      render plain: 'File not found', status: :not_found
      return
    end
    
    # Servir o arquivo
    send_file(file_path, type: 'video/mp4', disposition: 'inline')
  end
end
