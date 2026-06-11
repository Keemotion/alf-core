module Alf
  module Support

    TO_RUBY_THROUGH_INSPECT = [
      NilClass,
      TrueClass,
      FalseClass,
      Integer,
      Float,
      String,
      Symbol,
      Class,
      Module,
      Regexp
    ].freeze

    # Converts `value` to a ruby literal
    #
    # This method is provided for code generation mechanisms used by Alf in
    # various places (such as .rash files). The to_ruby_literal contract is
    # such that the following invariant holds:
    #
    #     eval(to_ruby_literal(value)) == value
    #
    # This contract is ensured by the Alf rule set for various ruby values.
    # It delegates the job to `value.to_ruby_literal` provided this method
    # exists. In such case, the implementation must be such that the invariant
    # above is met.
    #
    # In every case, an invocation to this method only makes sense provided that
    # `value` denotes a pure value, with the obvious semantics (from TTM).
    #
    # @param [Object] value any ruby object that denotes a pure value.
    # @return [String] a ruby literal for `value`
    def to_ruby_literal(value)
      ToRubyLiteral.apply(value)
    end

    ToRubyLiteral = Alf::Support::CoercionRules.new do |g|
      g.main_target_domain = :to_ruby_literal

      g.upon(Object) do |value, _target_domain|
        value.to_ruby_literal { throw :nextrule }
      end

      safe = lambda { |value, _target_domain| TO_RUBY_THROUGH_INSPECT.include?(value.class) }
      g.coercion(safe) { |value, _target_domain| value.inspect }

      g.coercion(Range) do |value, _target_domain|
        if TO_RUBY_THROUGH_INSPECT.include?(value.first.class) && TO_RUBY_THROUGH_INSPECT.include?(value.last.class)
          value.inspect
        else
          throw :nextrule
        end
      end

      g.coercion(Array) do |value, _target_domain|
        "[" + value.map { |item| g.apply(item) }.join(', ') + "]"
      end

      g.coercion(Hash) do |value, _target_domain|
        "{" + value.map { |key, item| "#{g.apply(key)} => #{g.apply(item)}" }.join(', ') + "}"
      end

      g.coercion(Time) { |value, _target_domain| "Time.parse('#{value.iso8601}')" }
      g.coercion(DateTime) { |value, _target_domain| "DateTime.parse('#{value.iso8601}')" }

      g.fallback(Object) do |value, _target_domain|
        "Marshal.load(#{Marshal.dump(value).inspect})"
      end
    end

  end # module Support
end # module Alf
