# simple_gdscript_formatter

This project targets Godot 4.8 stable. Run the formatter regression tests with
`godot --headless --path . --script test/run_tests.gd`.

### Format GDScript and shaders (`Ctrl + Alt + L`)
*no Python dependencies*  
Formats GDScript using a lossless lexer, concrete syntax tree (CST), and a
structured layout printer. Implemented entirely in GDScript, with no runtime
dependencies.

Godot shader files (`.gdshader`) are also supported by a separate formatter.

Formatting conservatively organizes declarations by default, while preserving
strings, comments, and declaration-associated annotations. Variables and inner
classes stay in their original positions to preserve initialization order and
Inspector groups. Script annotations, warning regions, and standalone comments
also act as ordering boundaries. Other declarations, such as functions, are
sorted within those boundaries, including inside nested classes.

Set `simple_gdscript_formatter/organize_members` to `false` in Project Settings
to preserve all declaration order. Set `simple_gdscript_formatter/line_width`
to change the editor formatter's GDScript wrapping target (default `100`). The
formatter uses Godot's editor indentation settings for both indentation and
the width of tabs when measuring GDScript lines.

The formatter supports nested classes, lambdas, match branches, annotations,
typed collections, and multiline expressions. Both of the plugin's keyboard
shortcuts can be reassigned in **Editor Settings → Shortcuts** under
**Simple Gdscript Formatter** using Godot 4.6 or later. The shortcuts in this
README are the defaults.

Formatting preserves operator spellings and inline statements; it does not
enforce every recommendation in the Godot style guide. Collection type arguments
stay on one line, even when they exceed the requested line width, because Godot
does not allow implicit line breaks in them.

### Open in External Editor (`Ctrl + E`)
*Bypasses the "Use External Editor" setting*  
Opens the current file in your configured external editor (Rider/VS Code/etc.) without enabling `text_editor/external/use_external_editor` in Godot settings.
