module Domain
  module CoercionMethods

    def coercions(&block)
      @coercions ||= ::Alf::Support::CoercionRules.new do |coercions|
        coercions.main_target_domain = self
        coercions.error_handler = lambda do |value, _target_domain, cause|
          raise cause if TypeError === cause
          domain_error!(value)
        end
      end
      @coercions.append(&block) if block
      @coercions
    end

    def coerce(arg)
      coercions.coerce(arg, self)
    end
    alias [] coerce
  end

  include CoercionMethods
end
