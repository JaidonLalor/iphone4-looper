<img src="resources/Icon@2x.png" width="57" alt="Looper icon">

# Looper

A loop player for a jailbroken iPhone 4 on iOS 4.2. It repeats one section of a song with no gap.

The audio is not included. [loops.txt](loops.txt) has the exact samples each loop was cut from.

## Build

You need a Mac with Xcode, `ldid`, `dpkg` and `iproxy`. The [Makefile](Makefile) also expects a `../toolchain` folder with:

- `bin/arm-apple-darwin11-ld`: the linker from [cctools-port](https://github.com/tpoechtrager/cctools-port)
- `sdks/iPhoneOS4.2.6.sdk`: made from the phone's own libraries with [tools/make-sdk.py](tools/make-sdk.py)

```
iproxy -s 127.0.0.1 2222:22
make install
make loops
```

## Add a loop

1. Decode the song with `ffmpeg`.
2. Find the repeat with `tools/find_loop.c` and cut it with `tools/cut_loop.c`.
3. Run `python3 tools/add_loop.py <title> <artist> <beat> <first>`, with the length of a beat and the time of a downbeat in seconds, then `make loops`.

If it starts on the wrong beat, move the start with `python3 tools/start_loop.py <title> <samples>`.

For testing over SSH, `uiopen looper:play` presses Play or Stop, `uiopen looper:` slides back to the menu and `uiopen looper:Genome` opens a loop.

The font is Geist, under the [SIL Open Font License](resources/fonts/OFL.txt).
