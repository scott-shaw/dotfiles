return {
    'orkansama/simple-file-compare.nvim',
    dependencies = {
        'folke/snacks.nvim',
    },
    config = function()
        local simpleFileCompare = require('simple-file-compare')
        simpleFileCompare.setup({
            mode = 'snacks',
        })
    end,
}
