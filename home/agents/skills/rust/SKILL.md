---
name: rust
description: Personal preferences for writing Rust. Use when writing, editing, reviewing or debugging Rust code (`.rs` files, `Cargo.toml`).
---

# Rust preferences

## Field init shorthand

When possible, prefer structs to be one-lined using field init shorthand. For example, prefer this:

```rust
let x = Coordinate::new(10);
let y = Coordinate::new(20);
let z = Coordinate::new(30);
let p = Point { x, y, z };
```

...over this:

```rust
let p = Point {
    x: Coordinate::new(10),
    y: Coordinate::new(20),
    z: Coordinate::new(30),
};
```

However, if `rustfmt` would have multi-lined the struct anyway because it's too wide, prefer the second version.

## Prefer type annotation over turbofish syntax

Prefer type annotation over turbofish syntax where it makes sense. For example, prefer this:

```rust
let foo: Vec<_> = iter.collect::<Vec<_>>();
```

...over this:

```rust
let foo = iter.collect::<Vec<_>>();
```

## Building

Before finishing a prompt and getting back to me, do `carbo build` so that it's already compiled when I get back.
