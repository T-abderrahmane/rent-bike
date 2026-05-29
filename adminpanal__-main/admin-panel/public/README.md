Place the provided GoBike logo image here as `gobike_logo.png` so the admin panel can show it in the header.

Quick copy commands (from project root):

Windows PowerShell:
```powershell
Copy-Item ..\rent_bike\assets\go_bike.png -Destination .\gobike_logo.png
```

Linux / macOS:
```bash
cp ../rent_bike/assets/go_bike.png ./gobike_logo.png
```

After adding the file you can rebuild the admin panel:

```bash
cd admin-panel
npm run build
```
