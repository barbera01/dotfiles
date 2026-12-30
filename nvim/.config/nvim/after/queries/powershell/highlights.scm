;; extends

; [CmdletBinding()] / [Parameter(...)] — attribute names
(attribute
  (attribute_name
    (type_spec
      (type_name
        (type_identifier) @attribute))))

; Mandatory, ValueFromPipeline, ... inside attribute arguments
(attribute_argument
  (simple_name) @variable.parameter)
