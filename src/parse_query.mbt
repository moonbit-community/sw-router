///|
#derive(Eq, Debug)
pub suberror QueryParseError {
  InvalidCharacter(Int32)
}

///|
pub impl Show for QueryParseError with fn output(self, logger) {
  match self {
    InvalidCharacter(index) => {
      logger.write_string("InvalidCharacter(")
      logger.write_object(index)
      logger.write_string(")")
    }
  }
}

///|
fn parse_query(query : String) -> QueryParamArray raise QueryParseError {
  let params = Array()
  let mut key_start = 0
  let mut value_start = 0
  let mut parse_state = 0 // 0 = key, 1 = value
  for index, char in query.iter2() {
    if char == '=' {
      if key_start == index {
        raise QueryParseError::InvalidCharacter(index)
      }
      value_start = index + 1
      parse_state = 1
    } else if char == '&' {
      if key_start == index {
        raise QueryParseError::InvalidCharacter(index)
      }
      let key = query[key_start:if parse_state == 0 {
        index
      } else {
        value_start - 1
      }].to_owned()
      let value = query[value_start:index].to_owned()
      params.push((key, value))
      key_start = index + 1
      parse_state = 0
    } else if char == ' ' {
      raise QueryParseError::InvalidCharacter(index)
    }
  }
  if key_start < query.length() {
    let key = query[key_start:if parse_state == 0 {
      query.length()
    } else {
      value_start - 1
    }].to_owned()
    let value = query[value_start:query.length()].to_owned()
    params.push((key, value))
  }
  return params
}

///|
test "parse_query/basic" {
  debug_inspect(
    parse_query("key1=value1&key2=value2"),
    content="[(\"key1\", \"value1\"), (\"key2\", \"value2\")]",
  )
  debug_inspect(
    parse_query("single=value"),
    content="[(\"single\", \"value\")]",
  )
  debug_inspect(parse_query("key="), content="[(\"key\", \"\")]")
}

///|
test "parse_query/duplicate_keys" {
  debug_inspect(
    parse_query("key=value1&key=value2"),
    content="[(\"key\", \"value1\"), (\"key\", \"value2\")]",
  )
  debug_inspect(
    parse_query("key=&key=value"),
    content="[(\"key\", \"\"), (\"key\", \"value\")]",
  )
}

///|
test "parse_query/invalid_input" {
  assert_eq(
    @test.expect_error(() => parse_query("=value")),
    QueryParseError::InvalidCharacter(0),
  ) // Empty key
  assert_eq(
    @test.expect_error(() => parse_query("key=value& ")),
    QueryParseError::InvalidCharacter(10),
  ) // Space character
  assert_eq(
    @test.expect_error(() => parse_query("&")),
    QueryParseError::InvalidCharacter(0),
  ) // Empty key
}

///|
test "parse_query/basic_parsing" {
  debug_inspect(
    parse_query("key1=value1&key2=value2"),
    content="[(\"key1\", \"value1\"), (\"key2\", \"value2\")]",
  )
}

///|
test "parse_query/empty_value" {
  debug_inspect(
    parse_query("key1=&key2=value2"),
    content="[(\"key1\", \"\"), (\"key2\", \"value2\")]",
  )
}

///|
test "parse_query/invalid_character" {
  assert_eq(
    @test.expect_error(() => parse_query("key1=value1&key with space=value2")),
    QueryParseError::InvalidCharacter(15),
  )
}
