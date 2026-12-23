test_that("Can safely serialise a json object using a schema", {
  schema <- '{
    "type": "object",
    "properties": {
        "a": {
            "type": "string"
        },
        "b": {
            "type": "array",
            "items": {
                "type": "string"
            }
        }
    }
}'

  v <- json_schema$new(schema, "ajv")
  x <- list(a = "x", b = "y")
  str <- v$serialise(x)
  expect_equal(str, structure('{"a":"x","b":["y"]}', class = "json"))
  expect_true(v$validate(str))
  expect_equal(json_serialise(x, schema), str)
})


test_that("Can't use imjv with serialise", {
  v <- json_schema$new("{}", "imjv")
  x <- list(a = "x", b = "y")
  expect_error(
    v$serialise(x),
    "json_serialise is only supported with engine 'ajv'")
})


test_that("Can safely serialise a json object using internal $ref", {
  schema <- '{
    "$schema": "http://json-schema.org/draft-04/schema#",
    "definitions": {
      "city": { "type": "string" },
      "tags": {
        "type": "array",
        "items": { "$ref": "#/definitions/city" }
      },
      "alias": { "$ref": "#/definitions/city" },
      "node": {
        "type": "object",
        "properties": {
          "city": { "$ref": "#/definitions/alias" },
          "tags": { "$ref": "#/definitions/tags" },
          "child": { "$ref": "#/definitions/node" }
        }
      }
    },
    "$ref": "#/definitions/node"
  }'

  v <- json_schema$new(schema, "ajv")
  x <- list(city = "Firenze", tags = "italy", child = list(city = "Roma"))
  str <- v$serialise(x)
  expect_equal(
    str,
    structure(
      '{"city":"Firenze","tags":["italy"],"child":{"city":"Roma"}}',
      class = "json"))
  expect_true(v$validate(str))
  expect_equal(json_serialise(x, schema), str)
})


test_that("Can safely serialise arrays of objects referencing definitions", {
  schema <- '{
    "definitions": {
      "city": { "type": "string" },
      "place": {
        "type": "object",
        "properties": {
          "city": { "$ref": "#/definitions/city" }
        }
      }
    },
    "type": "object",
    "properties": {
      "places": {
        "type": "array",
        "items": { "$ref": "#/definitions/place" }
      }
    }
  }'

  v <- json_schema$new(schema, "ajv")
  x <- list(places = list(list(city = "Firenze"), list(city = "Roma")))
  str <- v$serialise(x)
  expect_equal(
    str,
    structure('{"places":[{"city":"Firenze"},{"city":"Roma"}]}',
              class = "json"))
  expect_true(v$validate(str))
})


test_that("Can safely serialise using external file $ref", {
  parent <- '{
    "type": "object",
    "properties": {
      "place": { "$ref": "sub/middle.json" },
      "alias": { "$ref": "sub/middle.json#/definitions/greeting" }
    },
    "required": ["place", "alias"],
    "additionalProperties": false
  }'
  middle <- '{
    "definitions": {
      "greeting": { "$ref": "child.json" }
    },
    "type": "object",
    "properties": {
      "city": { "$ref": "child.json" }
    },
    "required": ["city"],
    "additionalProperties": false
  }'
  child <- '{
    "type": "string"
  }'

  path <- tempfile()
  dir.create(path)
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  subdir <- file.path(path, "sub")
  dir.create(subdir)
  writeLines(parent, file.path(path, "parent.json"))
  writeLines(middle, file.path(subdir, "middle.json"))
  writeLines(child, file.path(subdir, "child.json"))

  v <- json_schema$new(file.path(path, "parent.json"), "ajv")
  x <- list(place = list(city = "Firenze"), alias = "ciao")
  str <- v$serialise(x)
  expect_equal(
    str,
    structure('{"place":{"city":"Firenze"},"alias":"ciao"}', class = "json"))
  expect_true(v$validate(str))
})


test_that("Can safely serialise using $ref with subschema reference and 2020-12", {
  schema <- '{
    "$schema": "https://json-schema.org/draft/2020-12/schema#",
    "$defs": {
      "city": { "$anchor": "city", "type": "string" },
      "entry": {
        "type": "object",
        "properties": {
          "city": { "$ref": "#city" }
        }
      }
    }
  }'

  v <- json_schema$new(schema, "ajv", reference = "#/$defs/entry")
  x <- list(city = "Firenze")
  str <- v$serialise(x)
  expect_equal(str, structure('{"city":"Firenze"}', class = "json"))
  expect_true(v$validate(str))
})
