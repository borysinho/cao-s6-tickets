package main

import rego.v1

deny contains "La imagen debe declarar un UID numérico distinto de cero." if {
    not regex.match("^[1-9][0-9]*(:[0-9]+)?$", object.get(input, "User", ""))
}

deny contains "La imagen debe incluir un HEALTHCHECK activo." if {
    not healthcheck_activo
}

healthcheck_activo if {
    input.Healthcheck.Test[0] in {"CMD", "CMD-SHELL"}
    count(input.Healthcheck.Test) > 1
}
