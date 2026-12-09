function bwf --description 'Fuzzy-pick a Bitwarden entry, copy its password'
    rbw unlock; or return            # ask for the password before fzf owns the terminal
    set -l line (rbw list --fields id,name,user,folder \
        | fzf --delimiter=\t --with-nth=2.. --prompt='Vault > '); or return
    set -l id (string split -f1 \t -- $line)
    rbw get -- $id | wl-copy --sensitive --trim-newline; or return
    echo "copied — clears in 45s"
    sh -c 'sleep 45; wl-copy --clear' &; disown
end
