# frozen_string_literal: true

# IO-like object that writes to several targets, so a single Logger
# (one formatter, one set of request tags) can feed both stdout and the log file.
class MultiIO
  def initialize(*targets)
    @targets = targets
  end

  def write(*args)
    @targets.each { |target| target.write(*args) }
  end

  def close
    @targets.each(&:close)
  end
end
