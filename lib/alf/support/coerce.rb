module Alf
  Boolean = Domain.union(TrueClass, FalseClass) unless const_defined?(:Boolean, false)
end

module Alf
  module Support

    DRY_TYPES = Dry::Types

    # Defines the coercion rules used throughout Alf.
    Coercions = Alf::Support::CoercionRules.new do |g|
      g.error_handler = lambda { |value, target_domain, _cause|
        raise TypeError, "Unable to coerce `#{value.inspect}` to `#{target_domain}`", caller
      }

      def g.constant_lookup(value, target_domain)
        found = value.to_s.split('::').reject(&:empty?).inject(Kernel) do |current, name|
          current.const_get(name.to_sym)
        end
        belongs_to?(found, target_domain) ? found : throw(:nextrule)
      end

      g.upon(NilClass) { |_value, _target_domain| nil }

      g.upon(lambda { |_value, target_domain| target_domain.respond_to?(:coerce) }) do |value, target_domain|
        target_domain.coerce(value)
      end

      g.coercion(Object, String)  { |value, _target_domain| DRY_TYPES['coercible.string'][value] }
      g.coercion(String, Integer) { |value, _target_domain| DRY_TYPES['params.integer'][value] }
      g.coercion(String, Float)   { |value, _target_domain| DRY_TYPES['params.float'][value] }
      g.coercion(String, Boolean) { |value, _target_domain| DRY_TYPES['params.bool'][value] }
      g.coercion(Integer, Float)  { |value, _target_domain| DRY_TYPES['coercible.float'][value] }
      g.coercion(String, Symbol)  { |value, _target_domain| DRY_TYPES['coercible.symbol'][value] }
      g.coercion(String, Regexp)  { |value, _target_domain| Regexp.compile(value) }
      g.coercion(Symbol, Class)   { |value, target_domain| g.constant_lookup(value, target_domain) }
      g.coercion(Symbol, Module)  { |value, target_domain| g.constant_lookup(value, target_domain) }
      g.coercion(String, Class)   { |value, target_domain| g.constant_lookup(value, target_domain) }
      g.coercion(String, Module)  { |value, target_domain| g.constant_lookup(value, target_domain) }
      g.coercion(String, Time)    { |value, _target_domain| Time.parse(value) }
      g.coercion(String, DateTime){ |value, _target_domain| DateTime.parse(value) }

      g.fallback(String) do |value, target_domain|
        target_domain.respond_to?(:parse) ? target_domain.parse(value.to_str) : throw(:nextrule)
      end
    end

    # Coerces a value to a particular domain.
    #
    # Example:
    #
    #   Support.coerce("123", Integer) # => 123
    #
    # @param [Object] val any value
    # @param [Class] domain a domain, represented by a ruby class
    # @return [Object] an instance of `domain` resulting from the coercion
    # @raise [TypeError] if something goes wrong
    def coerce(val, domain)
      Coercions.apply(val, domain)
    end

  end # module Support
end # module Alf
