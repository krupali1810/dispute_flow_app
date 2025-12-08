# Pagy initializer file
# Customize only what you really need and notice that Pagy works also without any of the following lines.
# Should you just cherry pick part of this file, please maintain the require-order.

# Extras
# See https://ddnexus.github.io/pagy/extras

# Backend Extras
# Array extra: Paginate arrays efficiently avoiding expensive array-wrapping and without overriding
require "pagy/extras/array"

# Instance variables
# See https://ddnexus.github.io/pagy/api/pagy#instance-variables
Pagy::DEFAULT[:items] = 20        # items per page
Pagy::DEFAULT[:size]  = [ 1, 4, 4, 1 ] # nav bar links
