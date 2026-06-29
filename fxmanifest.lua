fx_version 'cerulean'
game 'gta5'

author 'the_scalar'
description 'МКПП и Круиз-контроль для QBX'
version '1.01.0'

shared_script '@ox_lib/init.lua'

dependencies {
    'qbx_core',
    'ox_lib'
}

client_script 'client.lua'
