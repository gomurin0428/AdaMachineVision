# AMV Flow editor (JavaFX)

The editor of AMV Flow ([`docs/FLOW_EDITOR_DESIGN.md`](../../docs/FLOW_EDITOR_DESIGN.md)
6 and 7): a JavaFX application that calls the Ada engine of
[`optional/flow`](../flow/README.md), built as the shared library
`amvflow`, through its C API with Java's Foreign Function & Memory API,
in the same process.

| Project | |
|---|---|
| `amv-flow-native` | `amv.flow.nativeapi.Flow`: the C API of `optional/flow/include/amv_flow.h` as a Java class (no JavaFX); a small JSON reader |
| `amv-flow-editor` | the JavaFX editor |

## Building and running

Needs Java 25 (the Foreign Function & Memory API is final from Java 22)
and Gradle 9; JavaFX 25.0.5 and JUnit come from Maven Central. Build the
engine library first, from the repository's root:

```sh
make test-flow            # also writes the example flow and images into build/flow-test
make build-flow-c         # build/flow-c-lib/libamvflow.dll (.so, .dylib)
make build-flow-c-camera  # or with the Camera node: build/flow-c-camera-lib (needs Aravis)
```

The Gradle build uses the camera library when it has been built, else the
plain one. On Windows the binding adds the library's own directory to the
DLL search path, so the Aravis and GLib DLLs next to it are found.

Then, in `optional/flow_editor`:

```sh
gradle :amv-flow-native:test          # the binding against the library
gradle :amv-flow-editor:run           # the editor with an empty flow
gradle :amv-flow-editor:run -Pflow=build/flow-test/align.amvflow
gradle :amv-flow-editor:installDist   # amv-flow-editor/build/install/amv-flow-editor
```

`run` works in the repository's root and finds the library in
`build/flow-c-camera-lib` when there is one, else in `build/flow-c-lib`;
give another with `-PamvFlowLibrary=<path>` (a relative path is taken from
the repository's root). The
installed launcher takes the library from `-Damv.flow.library=<path>` in
`JAVA_OPTS` (or `libamvflow` in the working directory) and the arguments
`[--operator] [--live] [--display NODE] [flow file [image file or folder
of images]]` (the options: see the operator screen below):

```sh
set JAVA_OPTS=-Damv.flow.library=D:\...\build\flow-c-lib\libamvflow.dll
amv-flow-editor build\flow-test\align.amvflow build\flow-test\align_scene_1.bmp
```

## Packaging

```sh
gradle :amv-flow-editor:jpackage    # amv-flow-editor/build/package/AMV Flow Editor
```

makes a self-contained copy of the editor with jpackage (part of the
JDK): a Java runtime, the jars and the engine library (the camera build
when there is one, with the Aravis DLLs next to it), and a launcher that
finds the library itself. `-PpackageType=msi` (or `exe`, `deb`, `rpm`,
`dmg`, `pkg`) makes an installer instead, where jpackage has the tools for
it (WiX on Windows). The Windows CI job builds the package with the
Camera node (Aravis from its pinned release, `tools/build_aravis_windows.sh`)
and keeps it as the artifact `amv-flow-editor-windows`.

The package has a `licenses` folder (`amv-flow-editor/package-licenses`
and more): AMV's licence, JavaFX's notices, and for the camera build the
licence, version and source of each DLL next to the engine
(`THIRD-PARTY-DLLS.txt`). `make build-flow-c-camera` writes those of the
DLLs it copies, with `tools/third_party_notices.sh`, and `jpackage`
refuses to package a DLL that has none. The CI job also keeps the sources
of the LGPL libraries among them (`build/flow-c-camera-lib/lgpl-sources.txt`)
as the artifact `amv-flow-editor-windows-lgpl-sources`, for the release to
carry next to the package.
Linux and macOS are not packaged yet: the engine library is only built
and tested on Windows so far.

## Using it

* **Tools** (left): drag a node kind onto the flow, or double-click it.
* **Flow** (centre, top): boxes with input ports on the left and output
  ports on the right, coloured by type; the flow's inputs and outputs are
  the boxes at either end. Drag a box by its title to move it; drag from
  an output port to an input port to link (the engine refuses links
  between types that do not match, a second link into one input and
  cycles, and the status line says why); click a link and press Delete to
  remove it, or a node and Delete to remove the node. A box's border shows
  its last result: green accept, orange reject, red error, grey skipped.
* **Image** (centre, bottom): the selected node's input image from the
  last run (a camera's own frame), with its regions in green and what it
  found in orange (an outline, such as the edge Circularity measured) and
  red (a point). The wheel zooms about the cursor, the right or middle
  button pans, a double click fits the image again. The node's regions
  are edited on the image: drag inside one to move it, a corner (square
  handle) to size it, the round handle to turn a rectangle, the handle on
  a circle's edge for its radius; an annulus (PolarUnwrap's region) has a
  square handle on each of its two arcs for the radii and round ones where
  it starts and ends (a full annulus has one: drag it to open the
  annulus). **Draw** next to a region parameter (in the properties)
  draws a new one: pick a rectangle, a rotated rectangle, a circle or an
  annulus, then drag on the image, from corner to corner or from the
  centre out (another mouse button cancels); it is placed in the image's
  selected space, so after a Fixture it follows the part. The drag works
  in the region's own space
  (a region in a fixtured space turns with the part), and on release the
  flow runs again.
* **Properties** (right): the node's name and parameters, with an editor
  for each (a number, a check box, a choice, a path with a file chooser,
  a shape as JSON); and the outputs of its last run. With no node
  selected: the flow's inputs, outputs and result.
* **Toolbar**: new, open, save; **Undo** / **Redo** (Ctrl+Z, Ctrl+Y or
  Ctrl+Shift+Z: every edit, moves of nodes included, up to 100); Open
  image sets the flow's image input and runs it; **Open folder** plays the
  images of a folder through it (the arrows or Page Up / Page Down, in
  name order); every change runs the flow again (F5 runs it too);
  **Live** (F6) runs it again and again, so that a flow starting with a
  Camera node shows each new frame, or one with an image input steps
  through the folder (edits made meanwhile apply at once); add flow inputs
  and outputs; the tally of the runs (OK: accepted or warned, NG: rejected
  or failed) and **Reset counts**; **Save recipe…** writes every
  parameter of every node to an `.amvrecipe` file (one product's
  settings), **Load recipe…** sets them again (Undo takes it back).
* **Flow zoom**: Ctrl + wheel over the flow; Ctrl+0 back to 100 %.

## The operator screen

The screen for the line: the verdict in large letters (**OK** green, OK
amber for a warning, **NG** red, ERROR, CANNOT RUN with the problems),
the message that goes with it, the image of one node with its regions and
what it found, the counts (inspected, OK, NG, OK rate) and the flow's
output values. An operator can start and stop live mode (F6), run once
(F5), step through a folder (Page Up / Page Down), change the recipe,
reset the counts (after asking), pick the node whose image is shown and
go full screen (F11); nothing else of the flow can be changed, and the
editor's keys do nothing there.

* From the editor: **Operator screen** in the toolbar (it shows the
  selected node's image when the node has one); **Back to editor**
  returns. Both screens share the flow: live mode and the counts go on.
* Alone, for the line's computer:

  ```sh
  amv-flow-editor --operator [--live] [--display NODE] FLOW [IMAGE | FOLDER]
  ```

  `--live` starts live mode at once; `--display` names the node whose
  image is shown (its id or name), else it is the last node with an
  image (the highest id). A flow that cannot be opened is an error
  dialog and the program ends: the operator has nothing to put right.

Not yet: a polygon region, the C API's
image transfer without a copy (`PixelBuffer`).
