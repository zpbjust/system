import subprocess,time,shutil
from pathlib import Path
app='/tmp/awakening-release-build/Build/Products/Debug-iphonesimulator/System.app'
root=Path('release-prep/2026-12-06/raw')
for device,uid in [('iphone','03B7C066-1DDF-41C2-A8DD-D39DF7ED5475'),('ipad','1AC4A93B-51E2-4218-9711-CE0D3AD8535A')]:
 subprocess.run(['xcrun','simctl','install',uid,app],check=True)
 data=Path(subprocess.check_output(['xcrun','simctl','get_app_container',uid,'com.zpbjust.system.promo','data'],text=True).strip())
 for scene in ['home','archive','protocols','history','store','paywall']:
  target=data/'Documents'/f'promo-{scene}.png'
  target.unlink(missing_ok=True)
  subprocess.run(['xcrun','simctl','terminate',uid,'com.zpbjust.system.promo'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
  subprocess.run(['xcrun','simctl','launch',uid,'com.zpbjust.system.promo',scene],check=True,stdout=subprocess.DEVNULL)
  for _ in range(40):
   if target.exists():break
   time.sleep(.25)
  if not target.exists():raise RuntimeError(f'UI render not ready: {device}/{scene}')
  shutil.copyfile(target,root/f'{device}-{scene}.png')
  print(device,scene,flush=True)
