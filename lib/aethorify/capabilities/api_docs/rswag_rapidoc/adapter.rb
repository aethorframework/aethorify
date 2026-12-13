# frozen_string_literal: true

require_relative "../rswag_scalar/adapter"

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagRapidoc
        # The api_docs capability with rswag and RapiDoc: the OpenAPI document and the patches are
        # RswagScalar's; only the page, its spec and the viewer's script change (adapter.yml).
        class Adapter < RswagScalar::Adapter
          MANIFEST = Manifest.load(__dir__)
        end
      end
    end
  end
end
