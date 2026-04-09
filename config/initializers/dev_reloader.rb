if Rails.env.development?
  Thread.new do
    # 1. Force the thread to crash loudly if something goes wrong
    Thread.current.abort_on_exception = true

    puts "Starting watcher"

    # 2. Use absolute paths to guarantee it finds the folder
    views_dir = Rails.root.join("app/views").to_s

    # 3. Watch for 'haml' files in the views directory
    watcher = ActiveSupport::FileUpdateChecker.new([], { views_dir => ["haml"] }) do
      puts "Haml Change Detected"
      Turbo::StreamsChannel.broadcast_refresh_to("dev_reloader")
    end

    # 4. The watch loop
    loop do
      watcher.execute_if_updated
      sleep 0.5
    end
  end
end