# encoding: UTF-8
# Stub minimal API SketchUp: cukup untuk menjalankan skrip builder headless.
# Sengaja meniru aturan index PolygonMesh yang sebenarnya (mulai dari 1)
# supaya bug seperti "point index 0 out of range" tertangkap di sini.

class Numeric
  def mm
    self
  end
end

module Geom
  class Point3d
    attr_reader :x, :y, :z
    def initialize(x, y, z)
      @x, @y, @z = x.to_f, y.to_f, z.to_f
    end
    def to_a
      [@x, @y, @z]
    end
  end

  class PolygonMesh
    NO_SMOOTH_OR_HIDE    = 0
    HIDE_BASED_ON_INDEX  = 1
    SOFTEN_BASED_ON_INDEX = 2
    AUTO_SOFTEN          = 4
    SMOOTH_SOFT_EDGES    = 8

    attr_reader :points, :polys

    def initialize(_np = 0, _nf = 0)
      @points = []
      @polys = []
    end

    def add_point(p)
      @points << p
      @points.length
    end

    def add_polygon(*args)
      idx = args.flatten
      idx.each do |i|
        if i.to_i < 1 || i.to_i > @points.length
          raise ArgumentError, "point index #{i} out of range"
        end
      end
      raise ArgumentError, 'polygon butuh minimal 3 titik' if idx.length < 3
      @polys << idx
      @polys.length
    end
  end
end

module Sketchup
  class Color
    attr_reader :r, :g, :b
    def initialize(r, g, b)
      @r, @g, @b = r, g, b
    end
  end

  class Material
    attr_accessor :color
  end

  class Materials
    def initialize
      @h = {}
    end
    def [](k)
      @h[k]
    end
    def add(k)
      @h[k] = Material.new
    end
  end

  class Entities
    attr_reader :groups, :meshes
    def initialize
      @groups = []
      @meshes = []
    end
    def add_group
      g = Group.new
      @groups << g
      g
    end
    def add_faces_from_mesh(mesh, _flags = 0)
      @meshes << mesh
      true
    end
  end

  class Group
    attr_accessor :name, :material
    attr_reader :entities
    def initialize
      @entities = Entities.new
    end
  end

  class View
    def zoom_extents; end
  end

  class Model
    attr_reader :active_entities, :materials, :active_view, :ops
    def initialize
      @active_entities = Entities.new
      @materials = Materials.new
      @active_view = View.new
      @ops = []
    end
    def start_operation(name, _ui = false)
      @ops << [:start, name]
    end
    def commit_operation
      @ops << [:commit]
    end
    def abort_operation
      @ops << [:abort]
    end
  end

  def self.active_model
    @model ||= Model.new
  end
end
