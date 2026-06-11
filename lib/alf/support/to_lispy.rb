module Alf
  module Support

    NOT_PROVIDED = Object.new.freeze

    # Converts `value` to a lispy expression.
    #
    # Example:
    #
    #     expr = Alf.examples.compile{
    #       project(:suppliers, [:name])
    #     }
    #     Support.to_lispy(expr)
    #     # => project(:suppliers, [:name])
    #
    # @param [Object] expr any ruby object denoting a lispy expression
    # @return [String] a lispy expression for `value`
    def to_lispy(expr, default = NOT_PROVIDED)
      ToLispy.apply(expr)
    rescue NotSupportedError
      raise if default == NOT_PROVIDED
      default
    end

    ToLispy = Alf::Support::CoercionRules.new do |r|

      # Delegate to #to_lispy if it exists
      lispy_able = lambda { |value, _target_domain| value.respond_to?(:to_lispy) }
      r.upon(lispy_able) do |value, _target_domain|
        value.to_lispy
      end

      r.fallback(Object) do |value, _target_domain|
        Support.to_ruby_literal(value) rescue value.inspect
      end

    end # ToLispy

  end # module Support
end # module Alf
