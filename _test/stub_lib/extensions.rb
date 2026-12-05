# encoding: UTF-8
# Stub SketchupExtension.
class SketchupExtension
  attr_accessor :version, :creator, :description
  def initialize(name, path)
    @name = name
    @path = path
  end
  def name
    @name
  end
  def path
    @path
  end
end

# Hanya dipakai kalau ada yang memuat asli; di stub tidak perlu.
unless defined?(Sketchup)
  module Sketchup
    def self.register_extension(_ext, _load_now)
      true
    end
  end
end
