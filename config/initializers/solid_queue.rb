# frozen_string_literal: true

# Configure SolidQueue to use the default database
Rails.application.configure do
  # Use the default database for SolidQueue in development
  # This ensures jobs are processed in separate worker processes
end
