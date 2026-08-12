module Claude
  # Wraps the parsed JSON stdout of a `claude -p ... --output-format json` run.
  Result = Struct.new(:session_id, :output_text, :success, :raw, keyword_init: true) do
    def success?
      !!success
    end
  end
end
