# Run as ai. Return only successful foreground commands.
def main [] {
    mut commands = []
    mut sessions = "order=asc"
    loop {
        let page = (^opencode api get $"/api/session?limit=100&($sessions)" | from json)
        for session in $page.data {
            mut messages = "order=asc"
            loop {
                let batch = (^opencode api get $"/api/session/($session.id)/message?type=assistant&limit=100&($messages)" | from json)
                let found = ($batch.data | each {|msg| $msg.content } | flatten
                    | where type == "tool" and name == "shell"
                    | where state.status == "completed" and state.metadata.exit? == 0
                    | where state.input.background? != true
                    | each {|part| $part.state.input.command })
                $commands = ($commands | append $found)
                if ($batch.data | length) < 100 { break }
                $messages = $"cursor=($batch.cursor.next | url encode --all)"
            }
        }
        if ($page.data | length) < 100 { break }
        $sessions = $"cursor=($page.cursor.next | url encode --all)"
    }

    $commands | str trim --right | uniq | to json -r
}
