-- Name lock: the resource only runs when its folder is called NoodleGPSSystems.
-- Every other script file starts with `if not NGS_OK then return end`.

NGS_OK = GetCurrentResourceName() == 'NoodleGPSSystems'

if not NGS_OK then
    print(('^1[NoodleGPSSystems]^7 resource is named "%s" - rename the folder to "NoodleGPSSystems". Not starting.'):format(
        GetCurrentResourceName()))
end
