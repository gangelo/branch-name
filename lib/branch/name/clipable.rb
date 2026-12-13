# frozen_string_literal: true

require 'English'
require 'os'

module Branch
  module Name
    module Clipable
      module_function

      def copy_to_clipboard(text)
        if OS.mac?
          copy_to_clipboard_macos text
        elsif OS.windows?
          copy_to_clipboard_windows text
        else
          false
        end
      end

      def copy_to_clipboard_macos(text)
        copy_to_clipboard_with(app: 'pbcopy', text: text)
      end

      def copy_to_clipboard_windows(text)
        copy_to_clipboard_with(app: 'clip', text: text)
      end

      def copy_to_clipboard_with(app:, text:)
        IO.popen(Array(app), 'w') { |pipe| pipe.puts text }
        $CHILD_STATUS.success?
      rescue SystemCallError, IOError
        false
      end
    end
  end
end
