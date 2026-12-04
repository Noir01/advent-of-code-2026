# Advent of Code 2026 in Zig

Use Zig 0.17.1. [Zig downloads](https://ziglang.org/download/)

The runner reads `inputs/dayNN.txt` at runtime and passes its contents as `input: []const u8` to `solve`. Both parts use the same input by default. Git ignores the puzzle input files.

Create a file such as `src/day01/part1.zig` and register it in the `parts` array in `src/main.zig`.

```zig
.{ .day = 1, .number = 1, .solve = @import("day01/part1.zig").solve },
```

```sh
zig build run -- 1 1
zig build run -- day01 part2 inputs/day01.sample.txt
zig build run -- all
zig build test
zig fmt build.zig build.zig.zon src
```

`zig build run -- all` and `zig build run` both run registered parts that have inputs and skip stubs. The optional input path for a single part is relative to the project root or absolute.

Each part exports `pub fn solve(allocator: std.mem.Allocator, input: []const u8, output: *std.Io.Writer) !void`. Use the allocator for temporary memory. Write a number with `try output.print("{d}", .{answer});` or text with `try output.writeAll(answer);`. The runner adds the trailing newline. Add `test` blocks alongside the solution to run them with `zig build test`.
