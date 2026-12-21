# frozen_string_literal: true

module Aethorify
  module CLI
    # For the reporters that print what `init` says as it goes: the groups of files an adapter leaves alone,
    # and the files it keeps that lack what the others use, are already said as warnings, so only
    # {JsonReporter} lists them apart.
    module NoHolds
      # @param _label [String] the adapter
      # @param _holds [Array<Capabilities::Hold>]
      def holds(_label, _holds); end

      # @param _label [String] the adapter
      # @param _gaps [Array<Capabilities::Gap>]
      def gaps(_label, _gaps); end
    end
  end
end
