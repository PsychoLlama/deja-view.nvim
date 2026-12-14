local config = require('deja-view.config')
local disk = require('deja-view.disk')

describe('disk', function()
  before_each(function()
    config.set_config({ save_dir = vim.fn.tempname() })
  end)

  after_each(function()
    vim.fn.delete(config.get_config().save_dir, 'rf')
    config.set_config(nil)
  end)

  describe('get_path', function()
    it('flattens paths into the save directory', function()
      assert.are.equal(
        vim.fs.joinpath(config.get_config().save_dir, '%path%to%file.txt'),
        disk.get_path('/path/to/file.txt')
      )
    end)

    it('escapes literal percent signs', function()
      assert.are.equal(
        vim.fs.joinpath(config.get_config().save_dir, '%100%%'),
        disk.get_path('/100%')
      )
    end)

    it('only hashes names over the file system limit', function()
      local longest = '/' .. ('a'):rep(254)

      assert.are.equal(
        '%' .. ('a'):rep(254),
        vim.fs.basename(disk.get_path(longest))
      )
      assert.are.equal(
        vim.fn.sha256(longest .. 'a'),
        vim.fs.basename(disk.get_path(longest .. 'a'))
      )
    end)
  end)

  it('round-trips a view through the file system', function()
    local view = { lnum = 10, col = 2, topline = 5 }
    disk.write('/path/to/file.txt', view)

    assert.are.same(view, disk.read('/path/to/file.txt'))
  end)

  it('round-trips views for paths too long to be a file name', function()
    local prefix = '/' .. ('directory/'):rep(40)
    local first = { lnum = 10, col = 2, topline = 5 }
    local second = { lnum = 20, col = 4, topline = 15 }
    disk.write(prefix .. 'first.txt', first)
    disk.write(prefix .. 'second.txt', second)

    assert.are.same(first, disk.read(prefix .. 'first.txt'))
    assert.are.same(second, disk.read(prefix .. 'second.txt'))
  end)

  it('returns nil for unknown files', function()
    assert.is_nil(disk.read('/never/saved.txt'))
  end)

  it('returns nil for corrupt storage files', function()
    disk.write('/path/to/file.txt', { lnum = 1 })
    vim.fn.writefile({ 'not json' }, disk.get_path('/path/to/file.txt'))

    assert.is_nil(disk.read('/path/to/file.txt'))
  end)
end)
