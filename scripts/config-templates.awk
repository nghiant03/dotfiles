BEGIN {
    RS = "\r?\n"
    deny = ARGV[1] ~ /\.deny$/
}
BEGINFILE { section = "" }

function manage(id, section) {
    if (!(id in allowed)) {
        allowed[id] = 1
        order[++count] = id
        group[id] = section
    }
}

{
    if (ARGIND == 3)
        lines[++n] = $0 RT

    text = $0
    gsub(/^[ \t]+|[ \t]+$/, "", text)
    if (text == "" || text ~ /^[#;]/)
        next
    if (ARGIND == 1 && deny) {
        if (text !~ /^\[.+\]$/) {
            print FILENAME ":" FNR ": expected a section header" > "/dev/stderr"
            exit 1
        }
        excluded[text] = 1
        next
    }
    if (text ~ /^\[.*\]$/) {
        section = text
        if (ARGIND == 3)
            header[section] = n
        next
    }
}

ARGIND == 1 {
    manage(section SUBSEP text, section)
    next
}

index($0, "=") {
    pos = index($0, "=")
    key = substr($0, 1, pos - 1)
    gsub(/^[ \t]+|[ \t]+$/, "", key)
    id = section SUBSEP key
    if (ARGIND == 2) {
        if (deny && length(excluded) && !(section in excluded))
            manage(id, section)
        if (id in allowed)
            setting[id] = key substr($0, pos)
    }
    if (ARGIND == 3 && id in setting) {
        lines[n] = setting[id] RT
        present[id] = 1
    }
}

END {
    if (!length(setting)) {
        print "No managed settings found in " ARGV[2] ", refusing to overwrite." > "/dev/stderr"
        exit 1
    }
    for (i = 1; i <= count; i++) {
        id = order[i]
        if (!(id in setting) || id in present)
            continue
        section = group[id]
        if (!(section in header)) {
            if (n)
                lines[n] = lines[n] (lines[n] ~ /\n$/ ? "\n" : "\n\n")
            header[section] = ++n
            lines[n] = section "\n"
        }
        h = header[section]
        if (lines[h] !~ /\n$/)
            lines[h] = lines[h] "\n"
        lines[h] = lines[h] setting[id] "\n"
    }
    for (i = 1; i <= n; i++)
        printf "%s", lines[i]
}
