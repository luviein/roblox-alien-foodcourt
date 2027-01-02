# Stall customization

The [catalog](catalog.csv) lists the 110 items pictured on the two expanded sheets. Shared/StallCatalog is authoritative for IDs and credit prices. The four starter themes are free. Other rows display Coming soon until a model is available.

## Adding a Tripo model

Import the finished model into a Studio test place. Use a Model named exactly like its catalog ID under ReplicatedStorage/StallAssets. Match the case. For a Rojo rebuild, keep the imported models in the project or a separately managed overlay. A temporary Studio import alone will be lost in a new build.

Use a clean, archivable Model with visible parts, no scripts, and a pivot at the mounting point. Local +Z faces customers. Use the optional CFrame attribute MountOffset for alignment. The renderer anchors imported parts and turns off collisions, touch and queries. Keep the booth opening, nameplate, cooking plate and walking lanes clear. Test with one imported item in a private build before distributing it. A matching model enables real credit purchases.

| Slot | Pivot relative to the counter floor center in studs (X, Y, Z) |
| --- | --- |
| theme | 0, 0, 0 |
| sign | 0, 11.2, 2.55 |
| roof | 7.8, 12.6, -1 |
| counter | -3.4, 4.19, 0 |
| lights | 0, 0.85, 1.8 |
| material | 0, 4.19, 0 |
| plants | 12.4, 0, 1 |
| effects | 0, 13, -1 |

Full themes supply their visible shell, retaining the existing collision structure, owner sign, plate and prep mat. A finish should sit just above the worktop. Effects need their own visual configuration. Static meshes do not add animation automatically.

## Verification

In a separate test experience with saving enabled, confirm the first choice, leave, and rejoin. Customize should open the editor on demand. Use a second client to verify that a preview, Cancel and an unconfirmed reset leave the live diner untouched. Check the confirmed total, ownership after reset, free re-equipping and persistence. Test keyboard, mouse and touch, and check placement from both the cooking and visitor views.
