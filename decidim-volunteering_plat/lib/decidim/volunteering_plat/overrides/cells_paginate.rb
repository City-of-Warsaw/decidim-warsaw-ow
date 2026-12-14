# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Overrides
      # WUM-2829: Kaminari 1.3 looks up pagination partials through the template's lookup context. In a cell that
      # context has no view paths, so the paginator of Decidim::CellsPaginateHelper ("../views/kaminari/...") is not
      # found. In cells, partials are rendered through the cell itself, as in Kaminari 1.2.
      module KaminariCellPartials
        def to_s(locals = {})
          @partial_cache = nil if @template.is_a?(::Cell::ViewModel)
          super
        end
      end
    end
  end
end
