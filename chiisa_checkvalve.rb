# encoding: UTF-8
# Loader extension Chiisa Check Valve.
require 'sketchup.rb'
require 'extensions.rb'

module Chiisa
  module CheckValve
    PLUGIN_NAME = 'Chiisa Check Valve'
    VERSION = '0.2.0'
    PATH = File.dirname(__FILE__)
  end
end

unless file_loaded?(__FILE__)
  ex = SketchupExtension.new(
    Chiisa::CheckValve::PLUGIN_NAME,
    File.join(Chiisa::CheckValve::PATH, 'chiisa_checkvalve', 'main.rb')
  )
  ex.version = Chiisa::CheckValve::VERSION
  ex.creator = 'Chiisa'
  ex.description = 'Check valve generator: swing Mueller DN50-DN400 (ANSI 125 / PN10) + wafer dual plate KITZ DN50-DN300 (PN16).'
  Sketchup.register_extension(ex, true)
  file_loaded(__FILE__)
end
