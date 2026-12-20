# HaLow forwarding on OpenMANET

Use one forwarding layer on a BATMAN HaLow network. Both setup wizards already set `mesh11sd.mesh_params.mesh_fwding=0`. The OpenMANET HaLow stack now selects the OpenMANET build of mesh11sd so a factory image also starts at zero. The daemon can reapply this global setting to HaLow interfaces after a manual `iw` change. Other bands use their own wireless settings.

## Deployment

Build a fresh firmware image with the updated packages feed. Check the image manifest for `openmanet_mesh11sd` and the absence of `morse_mesh11sd`. These packages own the same files. Use a firmware upgrade with configuration preservation for existing nodes. Installing both providers together is unsupported. Merge the separate openmanetd settings fix into its main branch before building the release image. The main-r20 source archive must be created after that merge so the build includes the new daemon code.

The first-boot UCI migration checks the restored wireless and network bindings. It changes a saved global value of 1 to 0 only for an active Morse mesh with confirmed BATMAN hard interface and master. It skips ambiguous and mixed HaLow meshes. It leaves multicast mode, power, path learning, and all other radio settings unchanged.

For standalone 802.11s forwarding, explicitly configure the desired value on a fresh image. Restored standalone settings are preserved. A single global setting cannot represent different forwarding policies for two HaLow meshes on the same node. Review mixed configurations individually.

## Verification

Check the saved policy and the live interface after the daemon has run for at least one check interval. Substitute the actual HaLow interface name if needed.

```sh
uci get mesh11sd.mesh_params.mesh_fwding
iw dev wlh0 get mesh_param mesh_fwding
batctl meshif bat0 if
```

On a BATMAN-only HaLow node, expect both values to be 0 and the HaLow hard interface to be active. Repeat after a settings save and reboot. These checks do not change the BATMAN force-flood setting.
