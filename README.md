# Recipe Chef

An iPhone app for rebuilding passwords from recipes. A recipe is a list of steps. The same recipe turns each site name into a different password. Passwords and secret codes are never saved.

This is an independent app inspired by the recipe method from the 2015 iPhone app Password Chef. It does not use the network and does not store anything in the cloud.

## Open on a Mac

1. Open `RecipeChef.xcodeproj` in Xcode.
2. Choose an iPhone simulator, or your iPhone if it is signed in with your Apple ID.
3. Run the RecipeChef scheme.

Recipes stay in the app’s storage on that device. Deleting the app deletes the recipes.

## What stays on the phone

- Recipe names, steps, and notes
- Optional passcode, stored in the Keychain
- Settings

The generated password and the secret code are typed when you use a recipe. They are not written to disk.
