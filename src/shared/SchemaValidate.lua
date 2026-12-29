local SchemaValidate = {}

local function addError(errs, path, message)
  table.insert(errs, path .. ": " .. message)
end

local function isFiniteNumber(value)
  return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function validateValue(schema, value, path, adapters, errs)
  if type(schema) ~= "table" or type(schema.Type) ~= "string" then
    addError(errs, path, "invalid schema")
    return false
  end

  if value == nil then
    if schema.Type == "nil" or schema.Optional == true then
      return true
    end
    addError(errs, path, "required value is missing")
    return false
  end

  local valid = true
  local expectedType = schema.Type

  if expectedType == "nil" then
    addError(errs, path, "expected nil")
    valid = false
  elseif expectedType == "number" then
    if not isFiniteNumber(value) then
      addError(errs, path, "expected a finite number")
      valid = false
    else
      if schema.Integer == true and value % 1 ~= 0 then
        addError(errs, path, "expected an integer")
        valid = false
      end
      if type(schema.Min) == "number" and value < schema.Min then
        addError(errs, path, "expected a value >= " .. tostring(schema.Min))
        valid = false
      end
      if type(schema.Max) == "number" and value > schema.Max then
        addError(errs, path, "expected a value <= " .. tostring(schema.Max))
        valid = false
      end
    end
  elseif expectedType == "string" then
    if type(value) ~= "string" then
      addError(errs, path, "expected string")
      valid = false
    end
  elseif expectedType == "boolean" then
    if type(value) ~= "boolean" then
      addError(errs, path, "expected boolean")
      valid = false
    end
  elseif expectedType == "table" then
    if type(value) ~= "table" then
      addError(errs, path, "expected table")
      return false
    end

    if type(schema.Fields) == "table" then
      for key, fieldSchema in pairs(schema.Fields) do
        validateValue(fieldSchema, value[key], path .. "." .. tostring(key), adapters, errs)
      end
      for key in pairs(value) do
        if schema.Fields[key] == nil then
          addError(errs, path, "unknown field " .. tostring(key))
          valid = false
        end
      end
    end

    if type(schema.Items) == "table" then
      local count = 0
      local maximumIndex = 0
      for key, child in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
          addError(errs, path, "expected a contiguous array")
          valid = false
        else
          count += 1
          maximumIndex = math.max(maximumIndex, key)
        end
        validateValue(schema.Items, child, path .. "[" .. tostring(key) .. "]", adapters, errs)
      end
      if count ~= maximumIndex then
        addError(errs, path, "expected a contiguous array")
        valid = false
      end
      if type(schema.MinItems) == "number" and count < schema.MinItems then
        addError(errs, path, "expected at least " .. tostring(schema.MinItems) .. " items")
        valid = false
      end
      if type(schema.MaxItems) == "number" and count > schema.MaxItems then
        addError(errs, path, "expected at most " .. tostring(schema.MaxItems) .. " items")
        valid = false
      end
    end

    if type(schema.KeySchema) == "table" or type(schema.ValueSchema) == "table" then
      for key, child in pairs(value) do
        if type(schema.KeySchema) == "table" then
          validateValue(schema.KeySchema, key, path .. "<key>", adapters, errs)
        end
        if type(schema.ValueSchema) == "table" then
          validateValue(schema.ValueSchema, child, path .. "[" .. tostring(key) .. "]", adapters, errs)
        end
      end
    end
  elseif expectedType == "Vector3" then
    local x = nil
    local y = nil
    local z = nil
    if type(adapters) == "table" and type(adapters.Vector3) == "function" then
      x, y, z = adapters.Vector3(value)
    elseif typeof(value) == "Vector3" then
      x = value.X
      y = value.Y
      z = value.Z
    end
    if not isFiniteNumber(x) or not isFiniteNumber(y) or not isFiniteNumber(z) then
      addError(errs, path, "expected a finite Vector3")
      valid = false
    end
  else
    addError(errs, path, "unsupported schema type " .. expectedType)
    valid = false
  end

  if valid and type(schema.Values) == "table" then
    local matched = false
    for _, allowed in ipairs(schema.Values) do
      if value == allowed then
        matched = true
        break
      end
    end
    if not matched then
      addError(errs, path, "value is not in the allowed list")
      valid = false
    end
  end

  return valid
end

function SchemaValidate.validate(schema, payload, adapters)
  local errs = {}
  validateValue(schema, payload, "payload", adapters, errs)
  return #errs == 0, errs
end

return SchemaValidate
