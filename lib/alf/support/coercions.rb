module Alf
  module Support
    class CoercionRules

      attr_accessor :main_target_domain
      attr_accessor :error_handler

      def initialize(&definition)
        @definitions = []
        @upons = []
        @rules = []
        @fallbacks = []
        @appender = :<<
        @main_target_domain = nil
        @error_handler = lambda do |value, target_domain, cause|
          raise(cause || TypeError.new("Unable to coerce `#{value.inspect}` to `#{target_domain}`"))
        end
        extend_rules(:<<, definition) if definition
      end

      def append(&block)
        extend_rules(:<<, block)
      end

      def prepend(&block)
        extend_rules(:unshift, block)
      end

      def upon(source, converter = nil, &convproc)
        @upons.send(@appender, [source, nil, converter || convproc])
        self
      end

      def delegate(method, &convproc)
        convproc ||= lambda { |value, _target_domain| value.public_send(method) }
        upon(lambda { |value, _target_domain| value.respond_to?(method) }, convproc)
      end

      def coercion(source, target = main_target_domain, converter = nil, &convproc)
        @rules.send(@appender, [source, target, converter || convproc])
        self
      end

      def fallback(source, converter = nil, &convproc)
        @fallbacks.send(@appender, [source, nil, converter || convproc])
        self
      end

      def coerce(value, target_domain = main_target_domain)
        return value if belongs_to?(value, target_domain)

        error = nil
        each_rule do |source, target, converter|
          next unless source.nil? || belongs_to?(value, source, target_domain)

          begin
            catch(:nextrule) do
              if target.nil? || subdomain?(target, target_domain)
                return convert(value, target_domain, converter)
              elsif subdomain?(target_domain, target)
                got = convert(value, target_domain, converter)
                return got if belongs_to?(got, target_domain)
              end
            end
          rescue StandardError => ex
            error ||= ex
          end
        end

        error_handler.call(value, target_domain, error)
      end
      alias apply coerce

      def dup
        copy = self.class.new
        @definitions.each do |definition|
          copy.send(:extend_rules, *definition)
        end
        copy.main_target_domain = main_target_domain
        copy.error_handler = error_handler
        copy
      end

      protected

      def belongs_to?(value, domain, target_domain = domain)
        if domain.is_a?(Proc) && domain.arity == 2
          domain.call(value, target_domain)
        else
          domain.respond_to?(:===) && (domain === value)
        end
      end

      def subdomain?(child, parent)
        (child == parent) || (parent >= child rescue false)
      end

      def extend_rules(appender, block)
        @definitions << [appender, block]
        @appender = appender
        block.call(self)
        self
      end

      def each_rule(&block)
        @upons.each(&block)
        @rules.each(&block)
        @fallbacks.each(&block)
      end

      def convert(value, target_domain, converter)
        if converter.respond_to?(:call)
          converter.call(value, target_domain)
        elsif converter.is_a?(Array)
          path = converter + [target_domain]
          path.inject(value) { |current, domain| coerce(current, domain) }
        else
          raise ArgumentError, "Unable to use #{converter} for coercing"
        end
      end
    end
  end
end
