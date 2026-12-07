"""Prepare the disposable native fixture for product-specific review screenshots."""
from pathlib import Path
import runpy
runpy.run_path('qa/prepare-promo.py')
out = Path('/tmp/awakening-promo-native/System')
p = out/'SystemApp.swift'
s = p.read_text().replace('UserDefaults.standard.set(true,forKey:', 'UserDefaults.standard.set(false,forKey:').replace('store.applyProAccess(true)', 'store.applyProAccess(false)')
p.write_text(s)
p = out/'Views/PaywallOverlayView.swift'
s = p.read_text().replace('String = RCConfiguration.ProductIDs.yearly', 'String = CommandLine.arguments.first(where: { RCConfiguration.ProductIDs.all.contains($0) }) ?? RCConfiguration.ProductIDs.yearly')
p.write_text(s)
print('Isolated fixture only: free paywall, configured sample prices, selected product from launch argument')
