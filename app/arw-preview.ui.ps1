$reader = New-Object System.Xml.XmlNodeReader $xaml
$script:Window = [Windows.Markup.XamlReader]::Load($reader)
$script:PreviewImage = $script:Window.FindName("PreviewImage")
$script:PreviewOverlayBorder = $script:Window.FindName("PreviewOverlayBorder")
$script:PreviewOverlayText = $script:Window.FindName("PreviewOverlayText")
$script:ShowOverlayCheckBox = $script:Window.FindName("ShowOverlayCheckBox")
$script:EmptyText = $script:Window.FindName("EmptyText")
$script:DetailsText = $script:Window.FindName("DetailsText")
$script:SourceText = $script:Window.FindName("SourceText")
$script:ExifText = $script:Window.FindName("ExifText")
$script:AnalysisText = $script:Window.FindName("AnalysisText")
$script:CountText = $script:Window.FindName("CountText")
$script:FileList = $script:Window.FindName("FileList")
$script:PreviewBorder = $script:Window.FindName("PreviewBorder")
$script:PreviewHost = $script:Window.FindName("PreviewHost")
$script:AppStatusText = $script:Window.FindName("AppStatusText")
$script:QualityFastButton = $script:Window.FindName("QualityFastButton")
$script:QualityBalancedButton = $script:Window.FindName("QualityBalancedButton")
$script:QualitySharpButton = $script:Window.FindName("QualitySharpButton")
$script:FailFolderButton = $script:Window.FindName("FailFolderButton")
$script:ToggleFailButton = $script:Window.FindName("ToggleFailButton")
$script:MoveFailedButton = $script:Window.FindName("MoveFailedButton")
$script:FailFolderText = $script:Window.FindName("FailFolderText")
$script:ShowInfoCheckBox = $script:Window.FindName("ShowInfoCheckBox")
$script:InfoPanelBorder = $script:Window.FindName("InfoPanelBorder")
$script:InfoPanelSplitter = $script:Window.FindName("InfoPanelSplitter")
$script:InfoSplitterRow = $script:Window.FindName("InfoSplitterRow")
$script:InfoPanelRow = $script:Window.FindName("InfoPanelRow")
$browseButton = $script:Window.FindName("BrowseButton")
$refreshButton = $script:Window.FindName("RefreshButton")

$transformGroup = New-Object System.Windows.Media.TransformGroup
$script:PreviewScaleTransform = New-Object System.Windows.Media.ScaleTransform(1.0, 1.0)
$script:PreviewTranslateTransform = New-Object System.Windows.Media.TranslateTransform(0.0, 0.0)
[void]$transformGroup.Children.Add($script:PreviewScaleTransform)
[void]$transformGroup.Children.Add($script:PreviewTranslateTransform)
$script:PreviewImage.RenderTransform = $transformGroup
$script:PreviewImage.RenderTransformOrigin = New-Object System.Windows.Point(0.0, 0.0)
Set-PreviewCursor
Update-QualityButtons
Update-InfoPanelVisibility
Update-FailFolderText
Update-PreviewOverlayVisibility

if ($browseButton) {
    $browseButton.Add_Click({ Select-Folder })
}
if ($refreshButton) {
    $refreshButton.Add_Click({
        try {
            Refresh-Items -Path $script:CurrentFolder
        } catch {
            [System.Windows.MessageBox]::Show($_.Exception.Message, "ARW Quick Preview") | Out-Null
        }
    })
}
if ($script:FailFolderButton) {
    $script:FailFolderButton.Add_Click({ Select-FailFolder })
}
if ($script:QualityFastButton) {
    $script:QualityFastButton.Add_Click({
        Apply-QualityPreset -PresetName "Fast"
        Update-QualityButtons
        $script:RenderedPreviewKey = $null
        if ($script:FileList.SelectedItem) {
            Update-Preview
        }
    })
}
if ($script:QualityBalancedButton) {
    $script:QualityBalancedButton.Add_Click({
        Apply-QualityPreset -PresetName "Balanced"
        Update-QualityButtons
        $script:RenderedPreviewKey = $null
        if ($script:FileList.SelectedItem) {
            Update-Preview
        }
    })
}
if ($script:QualitySharpButton) {
    $script:QualitySharpButton.Add_Click({
        Apply-QualityPreset -PresetName "Sharp"
        Update-QualityButtons
        $script:RenderedPreviewKey = $null
        if ($script:FileList.SelectedItem) {
            Update-Preview
        }
    })
}
if ($script:ToggleFailButton) {
    $script:ToggleFailButton.Add_Click({ Toggle-FailSelection })
}
if ($script:MoveFailedButton) {
    $script:MoveFailedButton.Add_Click({ Move-FailedSelections })
}
if ($script:ShowInfoCheckBox) {
    $script:ShowInfoCheckBox.Add_Click({
        $script:ShowInfoPanel = [bool]$script:ShowInfoCheckBox.IsChecked
        Update-InfoPanelVisibility
        Save-AppSettings
    })
}
if ($script:ShowOverlayCheckBox) {
    $script:ShowOverlayCheckBox.Add_Click({
        $script:ShowPreviewOverlay = [bool]$script:ShowOverlayCheckBox.IsChecked
        Update-PreviewOverlayVisibility
        Save-AppSettings
    })
}
if ($script:FileList) {
    $script:FileList.Add_SelectionChanged({ Update-Preview })
    $script:FileList.Add_PreviewKeyDown({
        param($sender, $e)

        switch ($e.Key) {
            "Delete" {
                Toggle-FailSelection
                $e.Handled = $true
            }
            "Space" {
                Toggle-FailSelection
                $e.Handled = $true
            }
        }
    })
}
$script:Window.Add_Loaded({
    if ($script:FileList.Items.Count -gt 0 -and $script:FileList.SelectedIndex -lt 0) {
        $script:FileList.SelectedIndex = 0
    }
    Update-PreviewLayout
    Focus-FileList
    Set-AppStatus -Status "Ready"
})
$script:PreviewBorder.Add_SizeChanged({
    Update-PreviewLayout
    if ($script:PreviewZoom -gt 1.0) {
        Clamp-PreviewTranslation
    }
})
$script:InfoPanelBorder.Add_SizeChanged({
    if ($script:ShowInfoPanel -and $script:InfoPanelBorder.ActualHeight -gt 0) {
        $script:InfoPanelHeight = [Math]::Max(140.0, [double]$script:InfoPanelBorder.ActualHeight)
    }
})
$script:PreviewImage.Add_MouseLeftButtonDown({
    param($sender, $e)

    if (-not $script:PreviewImage.Source) {
        return
    }

    $position = $e.GetPosition($script:PreviewHost)
    if ($e.ClickCount -ge 2) {
        Reset-PreviewZoom
        $e.Handled = $true
        return
    }

    if ($script:PreviewZoom -le 1.0) {
        Zoom-PreviewAtPoint -HostPoint $position
    } else {
        $script:IsPreviewMouseDown = $true
        $script:PreviewMouseDownPoint = $position
        $script:PreviewImage.CaptureMouse() | Out-Null
    }

    $e.Handled = $true
})
$script:PreviewImage.Add_MouseMove({
    param($sender, $e)

    if ($script:IsPreviewMouseDown -and -not $script:IsPanningPreview -and $script:PreviewZoom -gt 1.0 -and $script:PreviewMouseDownPoint) {
        $currentPoint = $e.GetPosition($script:PreviewHost)
        $deltaX = [Math]::Abs($currentPoint.X - $script:PreviewMouseDownPoint.X)
        $deltaY = [Math]::Abs($currentPoint.Y - $script:PreviewMouseDownPoint.Y)
        if ($deltaX -ge $script:PreviewPanThreshold -or $deltaY -ge $script:PreviewPanThreshold) {
            Start-PreviewPan -HostPoint $script:PreviewMouseDownPoint
            Update-PreviewPan -HostPoint $currentPoint
            $e.Handled = $true
            return
        }
    }

    if ($script:IsPanningPreview) {
        Update-PreviewPan -HostPoint ($e.GetPosition($script:PreviewHost))
        $e.Handled = $true
    }
})
$script:PreviewImage.Add_MouseLeftButtonUp({
    param($sender, $e)

    if ($script:IsPanningPreview) {
        Stop-PreviewPan
        $e.Handled = $true
        return
    }

    if ($script:IsPreviewMouseDown -and $script:PreviewZoom -gt 1.0) {
        $script:IsPreviewMouseDown = $false
        $script:PreviewMouseDownPoint = $null
        if ($script:PreviewImage -and $script:PreviewImage.IsMouseCaptured) {
            $script:PreviewImage.ReleaseMouseCapture()
        }
        Reset-PreviewZoom
        $e.Handled = $true
    }
})
$script:PreviewImage.Add_LostMouseCapture({ Stop-PreviewPan })
$script:PreviewHost.Add_MouseWheel({
    param($sender, $e)

    if (-not $script:PreviewImage.Source) {
        return
    }

    Step-PreviewZoomAtPoint -HostPoint ($e.GetPosition($script:PreviewHost)) -WheelDelta $e.Delta
    $e.Handled = $true
})
$script:Window.Add_PreviewKeyDown({
    param($sender, $e)

    switch ($e.Key) {
        "Escape" {
            Reset-PreviewZoom
            $e.Handled = $true
        }
    }
})
$script:Window.Add_Closing({
    param($sender, $e)

    if ($script:SkipPendingFailPromptOnClose) {
        Stop-ThumbnailLoading
        Stop-PreviewPreloading
        Save-AppSettings
        return
    }

    $pendingFailedItems = Get-PendingFailedItems
    if ($pendingFailedItems.Count -le 0) {
        Stop-ThumbnailLoading
        Stop-PreviewPreloading
        Save-AppSettings
        return
    }

    $e.Cancel = $true
    $choice = Show-PendingFailedItemsDialog -FailedCount $pendingFailedItems.Count

    switch ($choice) {
        "close_anyway" {
            $script:SkipPendingFailPromptOnClose = $true
            Stop-ThumbnailLoading
            Stop-PreviewPreloading
            Save-AppSettings
            $script:Window.Dispatcher.BeginInvoke([action]{
                $script:Window.Close()
            }) | Out-Null
        }
        "move_and_close" {
            try {
                $moveSucceeded = Move-FailedSelections -ThrowOnError
                if ($moveSucceeded) {
                    $script:SkipPendingFailPromptOnClose = $true
                    Stop-ThumbnailLoading
                    Stop-PreviewPreloading
                    Save-AppSettings
                    $script:Window.Dispatcher.BeginInvoke([action]{
                        $script:Window.Close()
                    }) | Out-Null
                }
            } catch {
                [System.Windows.MessageBox]::Show($_.Exception.Message, "ARW Quick Preview") | Out-Null
                Set-AppStatus -Status "Ready"
            }
        }
        default {
            Set-AppStatus -Status "Close cancelled."
            Save-AppSettings
        }
    }
})

try {
    if (-not [string]::IsNullOrWhiteSpace($FolderPath) -and (Test-Path -LiteralPath $FolderPath -PathType Container)) {
        Refresh-Items -Path $FolderPath
    } else {
        $script:CurrentFolder = $null
        if ($script:CountText) {
            $script:CountText.Text = "No folder selected"
        }
        if ($script:Window) {
            $script:Window.Title = "ARW Quick Preview"
        }
        Update-FailFolderText
        Show-NoPreview -Message "No folder selected. Use Browse Folder to open a folder." -Item $null
        Set-AppStatus -Status "No folder selected."
    }

    [void]$script:Window.ShowDialog()
} catch {
    [System.Windows.MessageBox]::Show($_.Exception.Message, "ARW Quick Preview") | Out-Null
    exit 1
}
