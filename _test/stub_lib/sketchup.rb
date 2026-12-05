# encoding: UTF-8
# Stub minimal API SketchUp untuk uji headless plugin ini.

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

  class Transformation
    def initialize(*_args); end
  end

  class PolygonMesh
    NO_SMOOTH_OR_HIDE = 0
    SOFTEN_BASED_ON_INDEX = 2
    AUTO_SOFTEN = 4
    SMOOTH_SOFT_EDGES = 8

    attr_reader :points, :polys
    def initialize(_np = 0, _nf = 0)
      @points = []
      @polys = []
    end
    def add_point(p)
      # SketchUp menggabungkan titik yang hampir sama (toleransi model).
      # Tiru perilaku itu supaya bug index ketahuan di uji headless.
      tol = 0.0254
      @points.each_with_index do |q, i|
        if (q.x - p.x).abs < tol && (q.y - p.y).abs < tol && (q.z - p.z).abs < tol
          return i + 1
        end
      end
      @points << p
      @points.length
    end
    def add_polygon(*args)
      idx = args.flatten
      idx.each do |i|
        raise ArgumentError, "point index #{i} out of range" if i.to_i < 1 || i.to_i > @points.length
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

  class Selection
    attr_reader :items
    def initialize
      @items = []
    end
    def clear
      @items.clear
    end
    def add(e)
      @items << e
    end
  end

  class Entities
    attr_reader :groups, :meshes, :instances
    def initialize
      @groups = []
      @meshes = []
      @instances = []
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
    def add_instance(cdef, transform)
      i = Instance.new(cdef, transform)
      @instances << i
      cdef.used!
      i
    end
  end

  class Group
    attr_accessor :name, :material
    attr_reader :entities
    def initialize
      @entities = Entities.new
    end
  end

  class Instance
    attr_reader :definition, :transformation
    def initialize(cdef, t)
      @definition = cdef
      @transformation = t
    end
  end

  class ComponentDefinition
    attr_reader :entities, :attrs
    attr_accessor :name
    def initialize(name)
      @name = name
      @entities = Entities.new
      @attrs = {}
      @used = 0
    end
    def set_attribute(dict, key, val)
      @attrs["#{dict}/#{key}"] = val
    end
    def get_attribute(dict, key)
      @attrs["#{dict}/#{key}"]
    end
    def used!
      @used += 1
    end
    def count_used_instances
      @used
    end
  end

  class Definitions
    attr_reader :list
    def initialize
      @h = {}
      @list = []
    end
    def [](name)
      @h[name]
    end
    def add(name)
      d = ComponentDefinition.new(name)
      @h[name] = d
      @list << d
      d
    end
    def remove(d)
      @list.delete(d)
      @h.delete(d.name)
    end
  end

  class View
    def zoom_extents; end
  end

  class Model
    attr_reader :active_entities, :definitions, :materials, :selection,
                :active_view, :ops
    def initialize
      @active_entities = Entities.new
      @definitions = Definitions.new
      @materials = Materials.new
      @selection = Selection.new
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

  def self.register_extension(_ext, _load_now)
    true
  end
end

module UI
  class Command
    attr_accessor :menu_text, :tooltip, :status_bar_text, :small_icon, :large_icon
    attr_reader :name
    def initialize(name, &block)
      @name = name
      @block = block
    end
  end

  class Toolbar
    attr_reader :items
    def initialize(name)
      @name = name
      @items = []
    end
    def add_item(cmd)
      @items << cmd
    end
    def restore; end
    def show; end
  end

  class Menu
    attr_reader :items
    def initialize(name)
      @name = name
      @items = []
    end
    def add_submenu(name)
      m = Menu.new(name)
      @items << [:submenu, name]
      @last = m
      m
    end
    def add_item(name, &_block)
      @items << [:item, name]
    end
  end

  def self.menu(name)
    @menu ||= Menu.new(name)
  end

  def self.messagebox(msg)
    @message = msg
    nil
  end

  def self.last_message
    @message
  end
end

unless defined?(@_file_loaded)
  @_file_loaded = {}
end

def file_loaded?(f)
  @_file_loaded && @_file_loaded[f]
end

def file_loaded(f)
  @_file_loaded ||= {}
  @_file_loaded[f] = true
end
