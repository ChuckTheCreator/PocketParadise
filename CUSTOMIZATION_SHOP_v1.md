# Customization Shop Backend v1

Implemented cosmetic-first backend with persistence and future event compatibility.

## Included
- SKU registry (`CustomizationShopConfig.SKUs`)
- Ownership persistence (`Cosmetics.OwnedSkus`, `OwnedBuildUnlocks`, `OwnedBundles`)
- Free vs premium flags (`Premium` + `Currency`)
- Bundle support (`CustomizationShopConfig.Bundles`)
- Event-exclusive compatibility (`EventExclusive` key per SKU)

## Focus categories
- Banners
- Themed Tiles
- Animal Skins
- Decorative Structures

## Remotes
- `CustomizationBuySkuRequest`
- `CustomizationBuyBundleRequest`
- `CustomizationSelectRequest`

## Notes
- Premium currency uses placeholder field: `PremiumGems`.
- Functional structures remain unlocked by default to avoid pay-to-win.
- Decorative/themed depth is monetization-friendly while gameplay power remains neutral.
