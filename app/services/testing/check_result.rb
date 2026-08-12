module Testing
  CheckResult = Struct.new(:tool, :passed, :output, :skipped, keyword_init: true) do
    def passed?
      !!passed
    end

    def skipped?
      !!skipped
    end
  end
end
