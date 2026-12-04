# Velo for the web

The website version of Velo: a bike ride tracker that runs in your phone's browser.
You don't need a Mac. Open it in Safari and add it to your home screen.

**What it does:** live GPS map with your route, big speed readout, distance, moving time,
average and max speed, climbing, calories, auto-pause, voice updates every km or mile,
ride history with speed and elevation charts, GPX export (for Strava, Komoot and others),
weekly progress and personal records. An Apple Music player plays a playlist you paste in.
There's also a **Demo** button that simulates a ride.

## Open it in Safari

Live link (open it in **Safari** on your iPhone):

https://rawcdn.githack.com/moazehab2011/jarvis/60e96bbecd4c89216c25be90535bbb96cfbe5ce1/BikeTracker/web/index.html

Then tap **Share** → **Add to Home Screen**. This link always shows this exact version.
After an update, ask for the new link.

## Put it online yourself

It's a static site, so just these files. GPS only works over **https**.

- **Fastest:** go to <https://app.netlify.com/drop> and drag this `web` folder onto the page.
  You get an https link right away.
- Or use any static host: GitHub Pages, Cloudflare Pages, Vercel.

Then on your iPhone open the link in **Safari** → **Share** → **Add to Home Screen**.

## Limits compared with the iPhone app

- Browsers pause GPS when the screen locks, so Velo keeps the screen on while you ride
  (the screen wake lock needs iOS 16.4 or later). Use a handlebar mount.
- A website can't control the Music app. The built-in Apple Music player plays a playlist,
  album or song link you paste. Sign in at music.apple.com for full tracks instead of previews.
- Rides are saved in that browser on that phone only. Export GPX to keep a copy.
