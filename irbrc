if defined?(Rails)
  IRB.conf[:PROMPT][:RAILS] = {
    PROMPT_I: "#{Rails.env}> ",
    PROMPT_N: nil,
    PROMPT_S: nil,
    PROMPT_C: nil,
    RETURN: "=> %s\n",
  }
  IRB.conf[:PROMPT_MODE] = :RAILS

  # Some Rails helpers
  if Rails.env.development?
    module ActiveRecordExtensions
      module ClassMethods
        # Retreive a random record of model
        def random
          @_dev_record_count ||= count
          offset(rand(@_dev_record_count)).first
        end
      end

      def self.included(base)
        base.extend ClassMethods
      end
    end

    ActiveRecord::Base.include(ActiveRecordExtensions)
  end
end
