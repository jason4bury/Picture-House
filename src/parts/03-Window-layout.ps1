# Picture House, part 3 of 20: the main window layout (XAML).
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', 'Xaml', Justification = 'Used by a later part')]
param()

# =====================================================================================
#  Window layout
# =====================================================================================
$XamlText = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Picture House" Width="1560" Height="940" MinWidth="1180" MinHeight="680"
        WindowStartupLocation="CenterScreen" Background="#F3EEE4" FontFamily="Segoe UI" FontSize="13"
        Foreground="#1F1B16" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <!--COMBOSTYLES-->
    <SolidColorBrush x:Key="Paper" Color="#F3EEE4"/>
    <SolidColorBrush x:Key="Card" Color="#FFFCF6"/>
    <SolidColorBrush x:Key="Ink" Color="#1F1B16"/>
    <SolidColorBrush x:Key="InkFill" Color="#1F1B17"/>
    <SolidColorBrush x:Key="Muted" Color="#7B7266"/>
    <SolidColorBrush x:Key="Line" Color="#E2D9C9"/>
    <SolidColorBrush x:Key="Hover" Color="#ECE3D2"/>
    <SolidColorBrush x:Key="Accent" Color="#C8432B"/>
    <SolidColorBrush x:Key="AccentDark" Color="#A3341F"/>
    <SolidColorBrush x:Key="Teal" Color="#173F3E"/>
    <SolidColorBrush x:Key="TealLight" Color="#2A5F5C"/>
    <SolidColorBrush x:Key="Cream" Color="#F6EBD9"/>
    <SolidColorBrush x:Key="CreamDim" Color="#A6F6EBD9"/>
    <!-- controls take Windows' black text unless told otherwise; these follow the look -->
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#1F1B16"/></Style>
    <Style TargetType="RadioButton"><Setter Property="Foreground" Value="#1F1B16"/></Style>
    <Style TargetType="ListBox"><Setter Property="Foreground" Value="#1F1B16"/></Style>
    <Style TargetType="PasswordBox"><Setter Property="Foreground" Value="#1F1B16"/><Setter Property="Background" Value="#FFFCF6"/><Setter Property="CaretBrush" Value="#1F1B16"/></Style>

    <Style x:Key="BtnPrimary" TargetType="Button">
      <Setter Property="Background" Value="{StaticResource Accent}"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="18,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="18" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource AccentDark}"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="BtnGhost" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="Padding" Value="12,6"/>
      <Setter Property="Margin" Value="0,0,6,6"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="16" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Hover}"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="BtnRail" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Cream}"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="#2A5F5C" CornerRadius="8" Padding="14,9">
              <ContentPresenter HorizontalAlignment="Left" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#367470"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Margin" Value="0,0,4,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontSize" Value="13.5"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="Transparent" CornerRadius="17" Padding="15,7">
              <ContentPresenter x:Name="c" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Hover}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource InkFill}"/>
                <Setter Property="Foreground" Value="{StaticResource Cream}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Chip" TargetType="ToggleButton">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Margin" Value="0,0,6,6"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToggleButton">
            <Border x:Name="b" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="15" Padding="12,5">
              <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Hover}"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource Teal}"/>
                <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Teal}"/>
                <Setter Property="Foreground" Value="{StaticResource Cream}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Seg" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="6" Padding="11,5" Margin="0,0,4,0">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource InkFill}"/>
                <Setter Property="Foreground" Value="{StaticResource Cream}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="PickChip" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="15" Padding="13,5" Margin="0,0,6,6">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource Hover}"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource Teal}"/>
                <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Teal}"/>
                <Setter Property="Foreground" Value="{StaticResource Cream}"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Field" TargetType="TextBox">
      <Setter Property="Foreground" Value="#1F1B16"/>
      <Setter Property="CaretBrush" Value="#1F1B16"/>
      <Setter Property="Background" Value="{StaticResource Card}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="Padding" Value="9,6"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="7">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="H1" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="FontFamily" Value="Georgia"/>
      <Setter Property="FontSize" Value="30"/>
    </Style>
    <Style x:Key="H2" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="FontFamily" Value="Georgia"/>
      <Setter Property="FontSize" Value="19"/>
      <Setter Property="Margin" Value="0,0,0,8"/>
    </Style>
    <Style x:Key="Cap" TargetType="TextBlock">
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="Margin" Value="0,16,0,6"/>
    </Style>
    <Style x:Key="RailCap" TargetType="TextBlock">
      <Setter Property="FontSize" Value="10"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Foreground" Value="#80F6EBD9"/>
      <Setter Property="Margin" Value="12,16,0,6"/>
    </Style>
    <Style x:Key="CardBox" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource Card}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="10"/>
      <Setter Property="Padding" Value="18"/>
      <Setter Property="Margin" Value="0,0,14,14"/>
    </Style>

    <Style x:Key="RailItem" TargetType="ListBoxItem">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="bd" Background="Transparent" CornerRadius="7" Padding="10,7" Margin="0,1">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="#1AFFFFFF"/></Trigger>
              <Trigger Property="IsSelected" Value="True"><Setter TargetName="bd" Property="Background" Value="#2A5F5C"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="PlainItem" TargetType="ListBoxItem">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem"><ContentPresenter HorizontalAlignment="Stretch"/></ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="PickItem" TargetType="ListBoxItem">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="bd" Background="Transparent" CornerRadius="7" Padding="8,6" Margin="0,1">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="{StaticResource Hover}"/></Trigger>
              <Trigger Property="IsSelected" Value="True"><Setter TargetName="bd" Property="Background" Value="#E3D7C2"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="DataGrid">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Background" Value="{StaticResource Card}"/>
      <Setter Property="RowBackground" Value="{StaticResource Card}"/>
      <Setter Property="AlternatingRowBackground" Value="#FAF5EC"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="HorizontalGridLinesBrush" Value="{StaticResource Line}"/>
      <Setter Property="GridLinesVisibility" Value="Horizontal"/>
      <Setter Property="HeadersVisibility" Value="Column"/>
      <Setter Property="RowHeight" Value="30"/>
      <Setter Property="CanUserAddRows" Value="False"/>
      <Setter Property="CanUserDeleteRows" Value="False"/>
      <Setter Property="IsReadOnly" Value="True"/>
      <Setter Property="SelectionMode" Value="Single"/>
      <Setter Property="AutoGenerateColumns" Value="False"/>
    </Style>
    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Background" Value="{StaticResource Paper}"/>
      <Setter Property="Padding" Value="8,7"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
    </Style>
    <Style TargetType="DataGridCell">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Padding" Value="6,0"/>
      <Style.Triggers>
        <Trigger Property="IsSelected" Value="True">
          <Setter Property="Background" Value="#E3D7C2"/>
          <Setter Property="Foreground" Value="{StaticResource Ink}"/>
        </Trigger>
      </Style.Triggers>
    </Style>

    <!-- ===== A film on the wall ===== -->
    <DataTemplate x:Key="FilmTile">
      <Border Width="150" Margin="11,8,11,16" Background="Transparent" Cursor="Hand" ToolTip="{Binding Tip}">
        <StackPanel>
          <Grid Width="150" Height="225">
            <Grid.Style>
              <Style TargetType="Grid">
                <Setter Property="RenderTransform"><Setter.Value><TranslateTransform Y="0"/></Setter.Value></Setter>
                <Style.Triggers>
                  <Trigger Property="IsMouseOver" Value="True">
                    <Setter Property="RenderTransform"><Setter.Value><TranslateTransform Y="-4"/></Setter.Value></Setter>
                  </Trigger>
                </Style.Triggers>
              </Style>
            </Grid.Style>
            <Border CornerRadius="4" Background="{Binding ShelfBrush}">
              <Border.Effect><DropShadowEffect BlurRadius="12" ShadowDepth="3" Direction="270" Opacity="0.28"/></Border.Effect>
              <TextBlock Text="{Binding Title}" FontFamily="Georgia" FontSize="17" Foreground="#F6EBD9" TextWrapping="Wrap"
                         TextAlignment="Center" VerticalAlignment="Center" Margin="12"/>
            </Border>
            <Border CornerRadius="4">
              <Border.Background><ImageBrush ImageSource="{Binding Poster}" Stretch="UniformToFill"/></Border.Background>
            </Border>
            <Border Height="4" VerticalAlignment="Bottom" CornerRadius="0,0,4,4" Background="{Binding ShelfBrush}"/>
            <Border Visibility="{Binding ResVis}" Background="#E61F1B17" CornerRadius="3" Padding="5,1" Margin="6"
                    HorizontalAlignment="Left" VerticalAlignment="Top">
              <TextBlock Text="{Binding Res}" FontSize="10" FontWeight="Bold" Foreground="#F6EBD9"/>
            </Border>
            <Border Visibility="{Binding WatchedVis}" Width="24" Height="24" CornerRadius="12" Background="#173F3E"
                    BorderBrush="#F6EBD9" BorderThickness="1.5" Margin="6" HorizontalAlignment="Right" VerticalAlignment="Top">
              <TextBlock Text="✓" Foreground="#F6EBD9" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center" FontSize="12"/>
            </Border>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,7,10">
              <Border Visibility="{Binding ListVis}" Width="24" Height="24" CornerRadius="12" Background="#F6EBD9" Margin="3,0,0,0">
                <TextBlock Text="⌚" Foreground="#173F3E" FontSize="12" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Border>
              <Border Visibility="{Binding FavVis}" Width="24" Height="24" CornerRadius="12" Background="#F6EBD9" Margin="3,0,0,0">
                <TextBlock Text="♥" Foreground="#C8432B" FontSize="13" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Border>
            </StackPanel>
          </Grid>
          <TextBlock Text="{Binding Title}" FontWeight="SemiBold" Margin="1,9,0,0" TextTrimming="CharacterEllipsis" Foreground="{StaticResource Ink}"/>
          <TextBlock Text="{Binding Sub}" Foreground="#5B5348" FontSize="12.5" Margin="1,2,0,0" TextTrimming="CharacterEllipsis"/>
        </StackPanel>
      </Border>
    </DataTemplate>

    <DataTemplate x:Key="ShelfItem">
      <Grid>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="12"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>
        </Grid.ColumnDefinitions>
        <Border Width="4" Height="16" CornerRadius="2" Background="{Binding Brush}" HorizontalAlignment="Left"/>
        <TextBlock Grid.Column="1" Text="{Binding Name}" Foreground="#F6EBD9" TextTrimming="CharacterEllipsis"
                   Margin="{Binding Indent}" ToolTip="{Binding Tip}" VerticalAlignment="Center"/>
        <TextBlock Grid.Column="2" Text="{Binding Count}" Foreground="#99F6EBD9" FontSize="11" VerticalAlignment="Center" Margin="6,0,0,0"/>
      </Grid>
    </DataTemplate>

    <DataTemplate x:Key="CastCard">
      <Border Width="78" Margin="0,0,6,10" Background="Transparent" Cursor="Hand" ToolTip="{Binding Tip}">
        <StackPanel>
          <Grid Width="58" Height="58">
            <Ellipse Fill="#E2D9C9"/>
            <TextBlock Text="{Binding Initials}" Foreground="#7B7266" FontWeight="SemiBold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            <Ellipse><Ellipse.Fill><ImageBrush ImageSource="{Binding Photo}" Stretch="UniformToFill"/></Ellipse.Fill></Ellipse>
          </Grid>
          <TextBlock Text="{Binding Name}" FontSize="11" FontWeight="SemiBold" TextAlignment="Center" TextWrapping="Wrap" Margin="0,5,0,0" MaxHeight="30"/>
          <TextBlock Text="{Binding Role}" FontSize="10.5" Foreground="#7B7266" TextAlignment="Center" TextTrimming="CharacterEllipsis"/>
        </StackPanel>
      </Border>
    </DataTemplate>

    <DataTemplate x:Key="BarRow">
      <Grid Margin="0,3">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="130"/><ColumnDefinition Width="*"/><ColumnDefinition Width="44"/>
        </Grid.ColumnDefinitions>
        <TextBlock Text="{Binding Label}" TextTrimming="CharacterEllipsis" VerticalAlignment="Center" ToolTip="{Binding Label}" Margin="0,0,8,0"/>
        <!-- the bar fills its share of the space, so the number sits right after the longest bar -->
        <Grid Grid.Column="1" Height="14" VerticalAlignment="Center">
          <Grid.ColumnDefinitions><ColumnDefinition Width="{Binding BarStar}"/><ColumnDefinition Width="{Binding RestStar}"/></Grid.ColumnDefinitions>
          <Border CornerRadius="3" Background="{Binding Brush}" MinWidth="3"/>
        </Grid>
        <TextBlock Grid.Column="2" Text="{Binding ValueText}" Foreground="#7B7266" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      </Grid>
    </DataTemplate>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="236"/>
      <ColumnDefinition Width="*"/>
      <ColumnDefinition x:Name="colDetail" Width="0"/>
    </Grid.ColumnDefinitions>
    <Grid.RowDefinitions>
      <RowDefinition Height="*"/>
      <RowDefinition Height="40"/>
    </Grid.RowDefinitions>

    <!-- ================= Rail ================= -->
    <Border Grid.Column="0" Background="{StaticResource Teal}">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Margin="22,24,18,6">
          <TextBlock Text="Picture House" FontFamily="Georgia" FontStyle="Italic" FontSize="27" Foreground="{StaticResource Cream}"/>
          <TextBlock Text="F I L M    L I B R A R Y" FontSize="9.5" Foreground="#99F6EBD9" Margin="2,3,0,0"/>
          <Rectangle Height="2" Fill="{StaticResource Accent}" Width="44" HorizontalAlignment="Left" Margin="2,12,0,0"/>
        </StackPanel>
        <StackPanel DockPanel.Dock="Bottom" Margin="16,8,16,16">
          <Button x:Name="btnScan" Style="{StaticResource BtnRail}" Content="⟳   Rescan the NAS"/>
          <Button x:Name="btnMatchAll" Style="{StaticResource BtnRail}" Content="✦   Fetch missing film info" Margin="0,8,0,0"/>
          <TextBlock x:Name="txtLastScan" Foreground="#99F6EBD9" FontSize="11" Margin="3,10,0,0" TextWrapping="Wrap"/>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto">
          <StackPanel Margin="10,0,10,6">
            <TextBlock Text="BROWSE" Style="{StaticResource RailCap}"/>
            <ListBox x:Name="lbSmart" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource RailItem}" ItemTemplate="{StaticResource ShelfItem}">
              <ListBox.Template><ControlTemplate TargetType="ListBox"><ItemsPresenter/></ControlTemplate></ListBox.Template>
            </ListBox>
            <TextBlock Text="SHELVES  ·  YOUR NAS FOLDERS" Style="{StaticResource RailCap}"/>
            <ListBox x:Name="lbShelves" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource RailItem}" ItemTemplate="{StaticResource ShelfItem}">
              <ListBox.Template><ControlTemplate TargetType="ListBox"><ItemsPresenter/></ControlTemplate></ListBox.Template>
            </ListBox>
            <TextBlock x:Name="txtNoShelves" Foreground="#99F6EBD9" TextWrapping="Wrap" Margin="12,4,8,0" FontSize="12"
                       Text="No shelves yet. Add your NAS film folder in Settings, then press Rescan."/>
          </StackPanel>
        </ScrollViewer>
      </DockPanel>
    </Border>

    <!-- ================= Main ================= -->
    <Grid Grid.Column="1">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>
      <Grid Margin="24,18,20,4">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="Auto"/>
        </Grid.ColumnDefinitions>
        <WrapPanel VerticalAlignment="Center">
          <RadioButton x:Name="navLibrary" GroupName="nav" Style="{StaticResource Nav}" Content="Library" IsChecked="True"/>
          <RadioButton x:Name="navCollections" GroupName="nav" Style="{StaticResource Nav}" Content="Collections"/>
          <RadioButton x:Name="navTonight" GroupName="nav" Style="{StaticResource Nav}" Content="Tonight's Pick"/>
          <RadioButton x:Name="navPeople" GroupName="nav" Style="{StaticResource Nav}" Content="People"/>
          <RadioButton x:Name="navHealth" GroupName="nav" Style="{StaticResource Nav}" Content="Health"/>
          <RadioButton x:Name="navUpgrades" GroupName="nav" Style="{StaticResource Nav}" Content="Upgrades"/>
          <RadioButton x:Name="navStats" GroupName="nav" Style="{StaticResource Nav}" Content="Stats"/>
          <RadioButton x:Name="navUtilities" GroupName="nav" Style="{StaticResource Nav}" Content="Utilities"/>
          <RadioButton x:Name="navSettings" GroupName="nav" Style="{StaticResource Nav}" Content="Settings"/>
          <Button x:Name="btnAbout" Style="{StaticResource BtnGhost}" Content="About" Margin="14,0,0,0" VerticalAlignment="Center" ToolTip="About Picture House and credits"/>
        </WrapPanel>
        <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
          <Grid Width="290">
            <TextBox x:Name="txtSearch" Style="{StaticResource Field}" Padding="15,3,5,3"/>
            <TextBlock Text="⌕" FontSize="16" Foreground="#7B7266" Margin="11,0,0,2" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBlock x:Name="txtSearchHint" Text="Search titles, people, genres…" Foreground="#9C9385" Margin="32,0,0,0"
                       VerticalAlignment="Center" IsHitTestVisible="False"/>
          </Grid>
          <Button x:Name="btnClearSearch" Style="{StaticResource BtnGhost}" Content="Clear" Margin="8,0,0,0" IsEnabled="False" ToolTip="Empty the search box"/>
          <Button x:Name="btnHelp" Style="{StaticResource BtnGhost}" Content="?" Width="34" Margin="8,0,0,0" FontWeight="Bold" ToolTip="Help"/>
          <Button x:Name="btnShowDetail" Style="{StaticResource BtnGhost}" Content="&#xE89F;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="14" Width="34" Margin="4,0,0,0" ToolTip="Show / hide the film panel"/>
        </StackPanel>
      </Grid>

      <TabControl x:Name="tabs" Grid.Row="1" Background="Transparent" BorderThickness="0" Padding="0" Foreground="#1F1B16">
        <TabControl.ItemContainerStyle>
          <Style TargetType="TabItem"><Setter Property="Visibility" Value="Collapsed"/><Setter Property="Foreground" Value="#1F1B16"/></Style>
        </TabControl.ItemContainerStyle>

        <!-- ===== Library ===== -->
        <TabItem>
          <Grid Margin="18,2,6,0">
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/>
            </Grid.RowDefinitions>
            <Grid Margin="8,8,10,4">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <StackPanel>
                <StackPanel Orientation="Horizontal">
                  <Border x:Name="bdShelfSwatch" Width="10" Height="26" CornerRadius="3" Background="{StaticResource Accent}" Margin="0,4,12,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="txtShelfTitle" Style="{StaticResource H1}" Text="All films"/>
                </StackPanel>
                <TextBlock x:Name="txtShelfSub" Foreground="{StaticResource Muted}" Margin="23,2,0,0"/>
              </StackPanel>
              <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Bottom">
                <TextBlock Text="Sort" Foreground="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,6,0"/>
                <ComboBox x:Name="cbSort" Width="160" VerticalContentAlignment="Center"/>
                <TextBlock Text="Group" Foreground="{StaticResource Muted}" VerticalAlignment="Center" Margin="14,0,6,0"/>
                <ComboBox x:Name="cbGroup" Width="110" Margin="0,0,14,0"/>
                <RadioButton x:Name="rbPosters" GroupName="view" Style="{StaticResource Seg}" Content="▦  Posters" IsChecked="True"/>
                <RadioButton x:Name="rbList" GroupName="view" Style="{StaticResource Seg}" Content="☰  List"/>
              </StackPanel>
            </Grid>
            <StackPanel Grid.Row="1">
            <WrapPanel Margin="8,10,0,6">
              <ToggleButton x:Name="tgUnwatched" Style="{StaticResource Chip}" Content="Unwatched"/>
              <ToggleButton x:Name="tgFavs" Style="{StaticResource Chip}" Content="♥  Favourites"/>
              <ToggleButton x:Name="tgList" Style="{StaticResource Chip}" Content="⌚  Watchlist"/>
              <ToggleButton x:Name="tgNoInfo" Style="{StaticResource Chip}" Content="Missing info"/>
              <ComboBox x:Name="cbGenre" Tag="filter" Width="140" Margin="6,0,6,6"/>
              <ComboBox x:Name="cbDecade" Tag="filter" Width="120" Margin="0,0,6,6"/>
              <ComboBox x:Name="cbRes" Tag="filter" Width="110" Margin="0,0,6,6"/>
              <Button x:Name="btnClearFilters" Style="{StaticResource BtnGhost}" Content="Clear filters"/>
            </WrapPanel>
            <Border x:Name="bdPeopleHits" Visibility="Collapsed" Margin="8,2,10,8" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="10" Padding="14,8,8,4">
              <DockPanel>
                <TextBlock DockPanel.Dock="Left" Text="PEOPLE" Style="{StaticResource Cap}" Margin="0,14,16,0" VerticalAlignment="Top"/>
                <ItemsControl x:Name="icPeopleHits">
                  <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                  <ItemsControl.ItemTemplate>
                    <DataTemplate>
                      <Border Tag="{Binding Tag}" Cursor="Hand" CornerRadius="24" Padding="4,4,16,4" Margin="0,0,8,4" Background="Transparent" ToolTip="Open in People">
                        <Border.Style><Style TargetType="Border"><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{StaticResource Hover}"/></Trigger></Style.Triggers></Style></Border.Style>
                        <StackPanel Orientation="Horizontal">
                          <Grid Width="40" Height="40">
                            <Ellipse Fill="#D8CCB7"/>
                            <TextBlock Text="{Binding Initials}" Foreground="#5B5348" FontSize="13" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                            <Ellipse><Ellipse.Fill><ImageBrush ImageSource="{Binding Photo}" Stretch="UniformToFill"/></Ellipse.Fill></Ellipse>
                          </Grid>
                          <StackPanel Margin="10,0,0,0" VerticalAlignment="Center">
                            <TextBlock Text="{Binding Name}" FontSize="14"/>
                            <TextBlock Text="{Binding Sub}" Foreground="{StaticResource Muted}" FontSize="12"/>
                          </StackPanel>
                        </StackPanel>
                      </Border>
                    </DataTemplate>
                  </ItemsControl.ItemTemplate>
                </ItemsControl>
              </DockPanel>
            </Border>
            </StackPanel>
            <ListBox x:Name="lbWall" Grid.Row="2" Background="Transparent" BorderThickness="0" HorizontalContentAlignment="Stretch"
                     ItemContainerStyle="{StaticResource PlainItem}"
                     VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.VirtualizationMode="Recycling"
                     VirtualizingPanel.ScrollUnit="Pixel" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <StackPanel>
                    <StackPanel Orientation="Horizontal" Visibility="{Binding HeaderVis}" Margin="12,14,0,4">
                      <TextBlock Text="{Binding Header}" FontFamily="Georgia" FontSize="21"/>
                      <TextBlock Text="{Binding HeaderSub}" Foreground="#7B7266" Margin="10,0,0,3" VerticalAlignment="Bottom"/>
                    </StackPanel>
                    <ItemsControl ItemsSource="{Binding Items}" ItemTemplate="{StaticResource FilmTile}">
                      <ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Rows="1" Columns="{Binding Cols}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                    </ItemsControl>
                  </StackPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <DataGrid x:Name="dgList" Grid.Row="2" Visibility="Collapsed" Margin="8,0,10,10">
              <DataGrid.Columns>
                <DataGridTextColumn Header="Title" Binding="{Binding Title}" Width="2*"/>
                <DataGridTextColumn Header="Year" Binding="{Binding YearText}" Width="60"/>
                <DataGridTextColumn Header="Shelf" Binding="{Binding Shelf}" Width="*"/>
                <DataGridTextColumn Header="Genres" Binding="{Binding GenreText}" Width="*"/>
                <DataGridTextColumn Header="Runtime" Binding="{Binding RuntimeText}" Width="75"/>
                <DataGridTextColumn Header="TMDb" Binding="{Binding RatingText}" Width="55"/>
                <DataGridTextColumn Header="Mine" Binding="{Binding MyStars}" Width="75"/>
                <DataGridTextColumn Header="Res" Binding="{Binding Res}" Width="60"/>
                <DataGridTextColumn Header="Size" Binding="{Binding SizeText}" Width="75"/>
                <DataGridTextColumn Header="Added" Binding="{Binding AddedText}" Width="95"/>
                <DataGridTextColumn Header="Seen" Binding="{Binding WatchedText}" Width="45"/>
              </DataGrid.Columns>
            </DataGrid>
            <TextBlock x:Name="txtEmpty" Grid.Row="2" Visibility="Collapsed" FontFamily="Georgia" FontStyle="Italic" FontSize="20"
                       Foreground="{StaticResource Muted}" HorizontalAlignment="Center" VerticalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" MaxWidth="460"/>
          </Grid>
        </TabItem>

        <!-- ===== Collections ===== -->
        <TabItem>
          <Grid Margin="26,10,10,10">
            <Grid.ColumnDefinitions><ColumnDefinition Width="320"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <DockPanel Margin="0,0,16,0">
              <StackPanel DockPanel.Dock="Top">
                <TextBlock Text="Collections" Style="{StaticResource H1}"/>
                <TextBlock x:Name="txtCollSummary" Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,10"/>
                <StackPanel Orientation="Horizontal" Margin="0,0,0,8">
                  <ComboBox x:Name="cbCollFilter" Tag="filter" Width="150" Margin="0,0,8,0"/>
                  <Button x:Name="btnCollRefresh" Style="{StaticResource BtnGhost}" Content="⟳  Check TMDb" Margin="0"/>
                </StackPanel>
              </StackPanel>
              <ListBox x:Name="lbColls" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource PickItem}"
                       ScrollViewer.HorizontalScrollBarVisibility="Disabled">
                <ListBox.ItemTemplate>
                  <DataTemplate>
                    <StackPanel>
                      <TextBlock Text="{Binding Name}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                      <StackPanel Orientation="Horizontal" Margin="0,4,0,0">
                        <Grid Width="150" Height="6">
                          <Border Background="#E2D9C9" CornerRadius="3"/>
                          <Border Background="{Binding Brush}" CornerRadius="3" Width="{Binding W}" HorizontalAlignment="Left"/>
                        </Grid>
                        <TextBlock Text="{Binding OwnedText}" Foreground="#7B7266" FontSize="11.5" Margin="10,-3,0,0"/>
                      </StackPanel>
                    </StackPanel>
                  </DataTemplate>
                </ListBox.ItemTemplate>
              </ListBox>
            </DockPanel>
            <Border Grid.Column="1" Style="{StaticResource CardBox}" Margin="0,0,10,0" Padding="0">
              <DockPanel>
                <StackPanel DockPanel.Dock="Top" Margin="22,20,22,4">
                  <TextBlock x:Name="txtCollName" FontFamily="Georgia" FontSize="25" TextWrapping="Wrap" Text="Pick a collection"/>
                  <TextBlock x:Name="txtCollInfo" Foreground="{StaticResource Muted}" Margin="0,4,0,0" TextWrapping="Wrap"/>
                  <TextBlock x:Name="txtCollOverview" TextWrapping="Wrap" Margin="0,10,0,0" MaxWidth="820" HorizontalAlignment="Left" Foreground="#4A433B"/>
                </StackPanel>
                <ScrollViewer VerticalScrollBarVisibility="Auto">
                  <ItemsControl x:Name="icParts" Margin="10,6,10,10">
                    <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                    <ItemsControl.ItemTemplate>
                      <DataTemplate>
                        <Border Width="160" Margin="12,8,6,14" Background="Transparent">
                          <StackPanel>
                            <Grid Width="160" Height="240" Cursor="Hand">
                              <Border CornerRadius="4" Background="#D8CCB7">
                                <TextBlock Text="{Binding Title}" FontFamily="Georgia" FontSize="16" Foreground="#5B5348" TextWrapping="Wrap" TextAlignment="Center" VerticalAlignment="Center" Margin="10">
                                  <TextBlock.Style><Style TargetType="TextBlock"><Setter Property="Visibility" Value="Collapsed"/>
                                    <Style.Triggers><DataTrigger Binding="{Binding Poster}" Value="{x:Null}"><Setter Property="Visibility" Value="Visible"/></DataTrigger></Style.Triggers>
                                  </Style></TextBlock.Style>
                                </TextBlock>
                              </Border>
                              <Border CornerRadius="4" Opacity="{Binding Opac}">
                                <Border.Background><ImageBrush ImageSource="{Binding Poster}" Stretch="UniformToFill"/></Border.Background>
                              </Border>
                              <Border Background="{Binding StatusBrush}" CornerRadius="3" Padding="7,2" Margin="7" HorizontalAlignment="Left" VerticalAlignment="Top">
                                <TextBlock Text="{Binding Status}" Foreground="White" FontSize="10" FontWeight="Bold"/>
                              </Border>
                            </Grid>
                            <TextBlock Text="{Binding Title}" FontWeight="SemiBold" Margin="0,8,0,0" TextTrimming="CharacterEllipsis" ToolTip="{Binding Title}"/>
                            <TextBlock Text="{Binding Sub}" Foreground="#7B7266" FontSize="11.5" TextTrimming="CharacterEllipsis"/>
                            <WrapPanel Margin="0,6,0,0">
                              <Button Style="{StaticResource BtnGhost}" Padding="7,2" FontSize="11" Margin="0,0,3,0" Content="+ Radarr" Tag="{Binding RadarrTag}" Visibility="{Binding MissingVis}"/>
                              <Button Style="{StaticResource BtnGhost}" Padding="7,2" FontSize="11" Margin="0,0,3,0" Content="Seerr" Tag="{Binding SeerrTag}" Visibility="{Binding MissingVis}"/>
                              <Button Style="{StaticResource BtnGhost}" Padding="7,2" FontSize="11" Margin="0" Content="TMDb" Tag="{Binding TmdbTag}"/>
                            </WrapPanel>
                          </StackPanel>
                        </Border>
                      </DataTemplate>
                    </ItemsControl.ItemTemplate>
                  </ItemsControl>
                </ScrollViewer>
              </DockPanel>
            </Border>
          </Grid>
        </TabItem>

        <!-- ===== Tonight's Pick ===== -->
        <TabItem>
          <Grid Margin="26,10,20,14">
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <StackPanel>
                <TextBlock Text="Tonight's Pick" Style="{StaticResource H1}"/>
                <TextBlock Text="Can't decide? Set the mood, then roll the dice." Foreground="{StaticResource Muted}" Margin="0,4,0,0"/>
              </StackPanel>
            </Grid>
            <Grid Grid.Row="1" Margin="0,4,0,12">
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto" MaxWidth="1100"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
              <Border Grid.Column="2" Grid.RowSpan="5" VerticalAlignment="Top" HorizontalAlignment="Center" Margin="0,10,0,0"
                      Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="12" Padding="34,10,34,14"
                      ToolTip="How many films match your choices">
                <StackPanel>
                  <TextBlock x:Name="txtPickPoolNum" FontFamily="Georgia" FontSize="46" Foreground="{StaticResource Accent}" HorizontalAlignment="Center"/>
                  <Border BorderBrush="{StaticResource Line}" BorderThickness="0,1,0,0" Padding="4,5,4,0" Margin="0,2,0,0">
                    <TextBlock x:Name="txtPickPool" FontSize="13" Foreground="{StaticResource Muted}" HorizontalAlignment="Center"/>
                  </Border>
                </StackPanel>
              </Border>
              <TextBlock Text="SHELF" Style="{StaticResource Cap}" Margin="0,14,18,0" VerticalAlignment="Top"/>
              <WrapPanel x:Name="wpPickShelf" Grid.Column="1" Margin="0,8,0,0"/>
              <TextBlock Grid.Row="1" Text="LENGTH" Style="{StaticResource Cap}" Margin="0,10,18,0" VerticalAlignment="Top"/>
              <WrapPanel x:Name="wpPickLen" Grid.Row="1" Grid.Column="1" Margin="0,4,0,0"><RadioButton x:Name="rbLenAny" GroupName="plen" Style="{StaticResource PickChip}" Tag="" Content="Any" IsChecked="True"/><RadioButton x:Name="rbLen100" GroupName="plen" Style="{StaticResource PickChip}" Tag="0-100" Content="Under 1h 40"/><RadioButton x:Name="rbLen120" GroupName="plen" Style="{StaticResource PickChip}" Tag="0-120" Content="Under 2h"/><RadioButton x:Name="rbLenLong" GroupName="plen" Style="{StaticResource PickChip}" Tag="121-999" Content="A long one (2h+)"/></WrapPanel>
              <TextBlock Grid.Row="2" Text="ERA" Style="{StaticResource Cap}" Margin="0,10,18,0" VerticalAlignment="Top"/>
              <WrapPanel x:Name="wpPickEra" Grid.Row="2" Grid.Column="1" Margin="0,4,0,0"><RadioButton x:Name="rbEraAny" GroupName="pera" Style="{StaticResource PickChip}" Tag="" Content="Any" IsChecked="True"/><RadioButton x:Name="rbEraClassic" GroupName="pera" Style="{StaticResource PickChip}" Tag="0-1969" Content="Classic"/><RadioButton x:Name="rbEra70" GroupName="pera" Style="{StaticResource PickChip}" Tag="1970-1979" Content="70s"/><RadioButton x:Name="rbEra80" GroupName="pera" Style="{StaticResource PickChip}" Tag="1980-1989" Content="80s"/><RadioButton x:Name="rbEra90" GroupName="pera" Style="{StaticResource PickChip}" Tag="1990-1999" Content="90s"/><RadioButton x:Name="rbEra00" GroupName="pera" Style="{StaticResource PickChip}" Tag="2000-2009" Content="2000s"/><RadioButton x:Name="rbEra10" GroupName="pera" Style="{StaticResource PickChip}" Tag="2010-2019" Content="2010s"/><RadioButton x:Name="rbEraNew" GroupName="pera" Style="{StaticResource PickChip}" Tag="2020-9999" Content="New"/></WrapPanel>
              <TextBlock Grid.Row="3" Text="FROM" Style="{StaticResource Cap}" Margin="0,10,18,0" VerticalAlignment="Top"/>
              <WrapPanel x:Name="wpPickFrom" Grid.Row="3" Grid.Column="1" Margin="0,4,0,0"><RadioButton x:Name="rbFromUnw" GroupName="pfrom" Style="{StaticResource PickChip}" Tag="unw" Content="Haven't watched" IsChecked="True"/><RadioButton x:Name="rbFromList" GroupName="pfrom" Style="{StaticResource PickChip}" Tag="list" Content="My watchlist"/><RadioButton x:Name="rbFromFav" GroupName="pfrom" Style="{StaticResource PickChip}" Tag="fav" Content="Favourites"/><RadioButton x:Name="rbFromAny" GroupName="pfrom" Style="{StaticResource PickChip}" Tag="any" Content="Anything"/></WrapPanel>
              <Button x:Name="btnPickReset" Grid.Row="4" Grid.Column="1" Style="{StaticResource BtnGhost}" Content="↺  Reset choices" HorizontalAlignment="Left" Margin="0,4,0,0" ToolTip="Back to any shelf, any length, any era, films you haven't watched"/>
            </Grid>
            <Border Grid.Row="2" Background="{StaticResource Teal}" CornerRadius="12" ClipToBounds="True">
              <Grid>
                <Image x:Name="imgPickBack" Stretch="UniformToFill" Opacity="0.16"/>
                <Grid Margin="30,24,36,24">
                  <Grid.ColumnDefinitions><ColumnDefinition Width="380"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                  <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
                    <Border x:Name="bdDice" Width="360" Height="360" Background="Transparent" Cursor="Hand" ToolTip="Roll the dice"/>
                    <TextBlock x:Name="txtDiceHint" Text="Click the dice to roll" Foreground="#C9F6EBD9" FontSize="17" HorizontalAlignment="Center" Margin="0,6,0,0"/>
                  </StackPanel>
                  <Grid x:Name="gdPickResult" Grid.Column="1" VerticalAlignment="Center" HorizontalAlignment="Center" Margin="10,0,20,0">
                    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
                    <TextBlock x:Name="txtPickRolled" Text="T O N I G H T ' S    P I C T U R E" Foreground="#D9F6EBD9" FontSize="14"/>
                    <Grid Grid.Row="1" Margin="0,14,0,0">
                      <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                      <Border x:Name="bdPickPoster" Width="300" Height="450" CornerRadius="6" Background="#2A5F5C" Cursor="Hand" Margin="0,0,40,0" Visibility="Collapsed" ToolTip="Open in the film panel">
                        <Border.Effect><DropShadowEffect BlurRadius="30" ShadowDepth="8" Direction="270" Opacity="0.5"/></Border.Effect>
                        <Grid>
                          <TextBlock x:Name="txtPickPosterTitle" FontFamily="Georgia" FontSize="22" Foreground="#F6EBD9" TextWrapping="Wrap" TextAlignment="Center" VerticalAlignment="Center" Margin="18"/>
                          <Border CornerRadius="6"><Border.Background><ImageBrush x:Name="ibPickPoster" Stretch="UniformToFill"/></Border.Background></Border>
                        </Grid>
                      </Border>
                      <StackPanel Grid.Column="1" VerticalAlignment="Center" MaxWidth="760" HorizontalAlignment="Left">
                        <TextBlock x:Name="txtPickTitle" FontFamily="Georgia" FontSize="40" FontStyle="Italic" Foreground="#C9F6EBD9" TextWrapping="Wrap" Text="Roll the dice and let fate choose."/>
                        <TextBlock x:Name="txtPickMeta" Foreground="#D9F6EBD9" FontSize="15" Margin="0,8,0,0" TextWrapping="Wrap"/>
                        <TextBlock x:Name="txtPickPlot" Foreground="#E6F6EBD9" FontSize="15" Margin="0,16,0,0" TextWrapping="Wrap" LineHeight="23" MaxHeight="210" TextTrimming="WordEllipsis"/>
                        <WrapPanel x:Name="wpPickButtons" Margin="0,22,0,0" Visibility="Collapsed">
                          <Button x:Name="btnPickPlay" Style="{StaticResource BtnPrimary}" Content="▶  Play it" Margin="0,0,8,8"/>
                          <Button x:Name="btnPickList" Style="{StaticResource BtnRail}" Content="⌚  Save to watchlist" Margin="0,0,8,8"/>
                          <Button x:Name="btnPickDetail" Style="{StaticResource BtnRail}" Content="Details" Margin="0,0,8,8"/>
                        </WrapPanel>
                      </StackPanel>
                    </Grid>
                    <StackPanel x:Name="spPickAlt" Grid.Row="2" Orientation="Horizontal" Margin="0,22,0,0" Visibility="Collapsed">
                      <TextBlock Text="OR MAYBE" Foreground="#C9F6EBD9" FontSize="12" FontWeight="Bold" VerticalAlignment="Center" Margin="0,0,14,0"/>
                      <ItemsControl x:Name="icPickAlt">
                        <ItemsControl.ItemsPanel><ItemsPanelTemplate><StackPanel Orientation="Horizontal"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                        <ItemsControl.ItemTemplate>
                          <DataTemplate>
                            <Border Width="90" Height="135" CornerRadius="4" Background="#2A5F5C" Margin="0,0,10,0" Cursor="Hand" ToolTip="{Binding Title}" Tag="{Binding Key}">
                              <Grid>
                                <TextBlock Text="{Binding Title}" FontFamily="Georgia" FontSize="11" Foreground="#F6EBD9" TextWrapping="Wrap" TextAlignment="Center" VerticalAlignment="Center" Margin="5"/>
                                <Border CornerRadius="4"><Border.Background><ImageBrush ImageSource="{Binding Poster}" Stretch="UniformToFill"/></Border.Background></Border>
                              </Grid>
                            </Border>
                          </DataTemplate>
                        </ItemsControl.ItemTemplate>
                      </ItemsControl>
                      <TextBlock Text="click one to swap it in" Foreground="#C9F6EBD9" FontSize="13" VerticalAlignment="Bottom" Margin="4,0,0,4"/>
                    </StackPanel>
                  </Grid>
                </Grid>
              </Grid>
            </Border>
          </Grid>
        </TabItem>

        <!-- ===== People ===== -->
        <TabItem>
          <Grid Margin="26,10,10,10">
            <Grid.ColumnDefinitions><ColumnDefinition Width="300"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <DockPanel Margin="0,0,16,0">
              <StackPanel DockPanel.Dock="Top">
                <TextBlock Text="People" Style="{StaticResource H1}"/>
                <TextBlock Text="Everyone in front of and behind the camera on your shelves." Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,10"/>
                <StackPanel Orientation="Horizontal" Margin="0,0,0,8">
                  <RadioButton x:Name="rbActors" GroupName="ppl" Style="{StaticResource Seg}" Content="Actors" IsChecked="True"/>
                  <RadioButton x:Name="rbDirectors" GroupName="ppl" Style="{StaticResource Seg}" Content="Directors"/>
                </StackPanel>
                <StackPanel Orientation="Horizontal" Margin="0,0,0,8">
                  <TextBlock Text="Sort" Foreground="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <RadioButton x:Name="rbPplCount" GroupName="pplsort" Style="{StaticResource Seg}" Content="Most films" IsChecked="True"/>
                  <RadioButton x:Name="rbPplDone" GroupName="pplsort" Style="{StaticResource Seg}" Content="Most complete" ToolTip="How many of their films you have"/>
                </StackPanel>
                <Grid Margin="0,0,0,6">
                  <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                  <TextBox x:Name="txtPeopleSearch" Style="{StaticResource Field}"/>
                  <Button x:Name="btnClearPeopleSearch" Grid.Column="1" Style="{StaticResource BtnGhost}" Content="Clear" Margin="8,0,0,0" IsEnabled="False" ToolTip="Empty the People search box"/>
                </Grid>
                <CheckBox x:Name="chkPeopleMulti" IsChecked="False" Visibility="Collapsed"/>
              </StackPanel>
              <ListBox x:Name="lbPeople" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource PickItem}"
                       ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="True">
                <ListBox.ItemTemplate>
                  <DataTemplate>
                    <Grid>
                      <Grid.ColumnDefinitions><ColumnDefinition Width="44"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                      <Grid Width="34" Height="34" HorizontalAlignment="Left">
                        <Ellipse Fill="#E2D9C9"/>
                        <TextBlock Text="{Binding Initials}" FontSize="11" Foreground="#7B7266" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        <Ellipse><Ellipse.Fill><ImageBrush ImageSource="{Binding Photo}" Stretch="UniformToFill"/></Ellipse.Fill></Ellipse>
                      </Grid>
                      <StackPanel Grid.Column="1" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Name}" TextTrimming="CharacterEllipsis"/>
                        <TextBlock Text="{Binding DoneText}" Visibility="{Binding DoneVis}" FontSize="11" Foreground="#7B7266"/>
                      </StackPanel>
                      <Border Grid.Column="2" Background="#E2D9C9" CornerRadius="9" Padding="7,1" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Count}" FontSize="11" FontWeight="SemiBold"/>
                      </Border>
                    </Grid>
                  </DataTemplate>
                </ListBox.ItemTemplate>
              </ListBox>
            </DockPanel>
            <ScrollViewer Grid.Column="1" VerticalScrollBarVisibility="Auto">
              <StackPanel Margin="12,6,10,16">
                <Grid>
                  <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                  <Border Width="140" Height="210" CornerRadius="6" Background="#E2D9C9" VerticalAlignment="Top">
                    <Border.Effect><DropShadowEffect BlurRadius="14" ShadowDepth="3" Direction="270" Opacity="0.25"/></Border.Effect>
                    <Border CornerRadius="6"><Border.Background><ImageBrush x:Name="ibPerson" Stretch="UniformToFill"/></Border.Background></Border>
                  </Border>
                  <StackPanel Grid.Column="1" Margin="22,0,0,0" MaxWidth="900" HorizontalAlignment="Left">
                    <TextBlock x:Name="txtPersonName" FontFamily="Georgia" FontSize="30" Text="Pick someone" TextWrapping="Wrap"/>
                    <TextBlock x:Name="txtPersonFacts" Foreground="#4A433B" FontSize="13.5" Margin="0,6,0,0" TextWrapping="Wrap"/>
                    <TextBlock x:Name="txtPersonInfo" Foreground="{StaticResource Muted}" Margin="0,4,0,0"/>
                    <StackPanel x:Name="bdPersonDone" Visibility="Collapsed" Margin="0,10,0,0" HorizontalAlignment="Left" Width="440">
                      <TextBlock x:Name="txtPersonDone" Foreground="{StaticResource Teal}" FontWeight="SemiBold"/>
                      <Grid Height="8" Margin="0,5,0,0">
                        <Grid.ColumnDefinitions><ColumnDefinition x:Name="cdPersonDoneA" Width="1*"/><ColumnDefinition x:Name="cdPersonDoneB" Width="1*"/></Grid.ColumnDefinitions>
                        <Border Grid.ColumnSpan="2" Background="#E2D9C9" CornerRadius="4"/>
                        <Border Background="{StaticResource Teal}" CornerRadius="4"/>
                      </Grid>
                    </StackPanel>
                    <TextBlock x:Name="txtPersonLoading" Foreground="{StaticResource Accent}" Margin="0,10,0,0" Visibility="Collapsed" Text="Getting details from TMDb…"/>
                    <TextBlock x:Name="txtPersonBio" TextWrapping="Wrap" LineHeight="20" Foreground="#2E2924" Margin="0,12,0,0" MaxHeight="120"/>
                    <WrapPanel Margin="0,8,0,0">
                      <Button x:Name="btnBioMore" Style="{StaticResource BtnGhost}" Content="Read more" Visibility="Collapsed"/>
                      <Button x:Name="btnPersonTmdb" Style="{StaticResource BtnGhost}" Content="TMDb ↗" Visibility="Collapsed"/>
                      <Button x:Name="btnPersonImdb" Style="{StaticResource BtnGhost}" Content="IMDb ↗" Visibility="Collapsed"/>
                    </WrapPanel>
                  </StackPanel>
                </Grid>
                <TextBlock x:Name="capPersonOwned" Text="ON YOUR SHELVES" Style="{StaticResource Cap}" Margin="2,22,0,4"/>
                <ItemsControl x:Name="icPeopleFilms" ItemTemplate="{StaticResource FilmTile}">
                  <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                </ItemsControl>
                <TextBlock x:Name="capPersonMore" Text="MORE FILMS" Style="{StaticResource Cap}" Margin="2,18,0,4" Visibility="Collapsed"/>
                <ItemsControl x:Name="icPersonMore">
                  <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                  <ItemsControl.ItemTemplate>
                      <DataTemplate>
                        <Border Width="160" Margin="12,8,6,14" Background="Transparent">
                          <StackPanel>
                            <Grid Width="160" Height="240" Cursor="Hand">
                              <Border CornerRadius="4" Background="#D8CCB7">
                                <TextBlock Text="{Binding Title}" FontFamily="Georgia" FontSize="16" Foreground="#5B5348" TextWrapping="Wrap" TextAlignment="Center" VerticalAlignment="Center" Margin="10">
                                  <TextBlock.Style><Style TargetType="TextBlock"><Setter Property="Visibility" Value="Collapsed"/>
                                    <Style.Triggers><DataTrigger Binding="{Binding Poster}" Value="{x:Null}"><Setter Property="Visibility" Value="Visible"/></DataTrigger></Style.Triggers>
                                  </Style></TextBlock.Style>
                                </TextBlock>
                              </Border>
                              <Border CornerRadius="4" Opacity="{Binding Opac}">
                                <Border.Background><ImageBrush ImageSource="{Binding Poster}" Stretch="UniformToFill"/></Border.Background>
                              </Border>
                              <Border Background="{Binding StatusBrush}" CornerRadius="3" Padding="7,2" Margin="7" HorizontalAlignment="Left" VerticalAlignment="Top">
                                <TextBlock Text="{Binding Status}" Foreground="White" FontSize="10" FontWeight="Bold"/>
                              </Border>
                            </Grid>
                            <TextBlock Text="{Binding Title}" FontWeight="SemiBold" Margin="0,8,0,0" TextTrimming="CharacterEllipsis" ToolTip="{Binding Title}"/>
                            <TextBlock Text="{Binding Sub}" Foreground="#7B7266" FontSize="11.5" TextTrimming="CharacterEllipsis"/>
                            <WrapPanel Margin="0,6,0,0">
                              <Button Style="{StaticResource BtnGhost}" Padding="7,2" FontSize="11" Margin="0,0,3,0" Content="+ Radarr" Tag="{Binding RadarrTag}" Visibility="{Binding MissingVis}"/>
                              <Button Style="{StaticResource BtnGhost}" Padding="7,2" FontSize="11" Margin="0,0,3,0" Content="Seerr" Tag="{Binding SeerrTag}" Visibility="{Binding MissingVis}"/>
                              <Button Style="{StaticResource BtnGhost}" Padding="7,2" FontSize="11" Margin="0" Content="TMDb" Tag="{Binding TmdbTag}"/>
                            </WrapPanel>
                          </StackPanel>
                        </Border>
                      </DataTemplate>
                    </ItemsControl.ItemTemplate>
                </ItemsControl>
              </StackPanel>
            </ScrollViewer>
          </Grid>
        </TabItem>

        <!-- ===== Health ===== -->
        <TabItem>
          <DockPanel Margin="26,10,26,14">
            <StackPanel DockPanel.Dock="Top">
              <TextBlock Text="Library health" Style="{StaticResource H1}"/>
              <TextBlock Text="Naming problems, missing artwork, duplicates, upgrade candidates — and how the NAS compares with Radarr." Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,12"/>
              <WrapPanel Margin="0,0,0,10">
                <Button x:Name="btnHealthRun" Style="{StaticResource BtnPrimary}" Content="Run checks" Margin="0,0,8,6"/>
                <Button x:Name="btnHealthRadarr" Style="{StaticResource BtnGhost}" Content="Compare with Radarr"/>
                <Button x:Name="btnHealthExport" Style="{StaticResource BtnGhost}" Content="Export CSV"/>
                <Button x:Name="btnHealthHtml" Style="{StaticResource BtnGhost}" Content="Export HTML report"/>
                <TextBlock Text="Show" Foreground="{StaticResource Muted}" VerticalAlignment="Center" Margin="12,0,6,6"/>
                <ComboBox x:Name="cbHealthFilter" Tag="filter" Width="300" Margin="0,0,0,6"/>
              </WrapPanel>
              <WrapPanel x:Name="wpHealthSummary" Margin="0,0,0,8"/>
            </StackPanel>
            <DataGrid x:Name="dgHealth">
              <DataGrid.Columns>
                <DataGridTextColumn Header="Issue" Binding="{Binding Issue}" Width="190"/>
                <DataGridTextColumn Header="Film" Binding="{Binding Film}" Width="*"/>
                <DataGridTextColumn Header="Shelf" Binding="{Binding Shelf}" Width="150"/>
                <DataGridTextColumn Header="Detail" Binding="{Binding Detail}" Width="1.4*"/>
                <DataGridTextColumn Header="Path" Binding="{Binding Path}" Width="1.4*"/>
              </DataGrid.Columns>
            </DataGrid>
          </DockPanel>
        </TabItem>

        <!-- ===== Upgrades & duplicates ===== -->
        <TabItem>
          <DockPanel Margin="26,10,26,14">
            <StackPanel DockPanel.Dock="Top">
              <TextBlock Text="Upgrades &amp; duplicates" Style="{StaticResource H1}"/>
              <TextBlock Text="Copies worth replacing, and films you have more than once. Nothing changes unless you press a button — Picture House never upgrades or deletes anything by itself." Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,12"/>
              <WrapPanel Margin="0,0,0,8">
                <RadioButton x:Name="rbUp1080" GroupName="upg" Style="{StaticResource Seg}" Content="Below 1080p" IsChecked="True"/>
                <RadioButton x:Name="rbUp4K" GroupName="upg" Style="{StaticResource Seg}" Content="Below 4K"/>
                <RadioButton x:Name="rbUpDupes" GroupName="upg" Style="{StaticResource Seg}" Content="Duplicates"/>
                <Button x:Name="btnUpRadarr" Style="{StaticResource BtnGhost}" Content="⟳  Check with Radarr" Margin="14,0,0,0"/>
              </WrapPanel>
              <TextBlock x:Name="txtUpSummary" Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="2,4,0,10"/>
              <Border x:Name="bdPicks" Visibility="Collapsed" Background="#FFFCF6" BorderBrush="#E3CF8F" BorderThickness="1" CornerRadius="10" Padding="14,10" Margin="0,0,10,12">
                <StackPanel>
                  <TextBlock Text="YOUR PICKS — copies you chose, followed until Radarr swaps them in" Style="{StaticResource Cap}" Margin="0,0,0,6"/>
                  <ItemsControl x:Name="icPicks">
                    <ItemsControl.ItemTemplate>
                      <DataTemplate>
                        <Grid Margin="0,4">
                          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                          <StackPanel>
                            <TextBlock Text="{Binding Title}" FontFamily="Georgia" FontSize="15"/>
                            <TextBlock Text="{Binding StateText}" Foreground="{Binding StateBrush}" TextWrapping="Wrap"/>
                            <ProgressBar Value="{Binding Pct}" Maximum="100" Height="6" Width="320" HorizontalAlignment="Left" Margin="0,4,0,3" Visibility="{Binding PctVis}"
                                         Foreground="#2A7F7A" Background="#E2D9C9" BorderThickness="0"/>
                            <TextBlock Text="{Binding Detail}" Foreground="{StaticResource Muted}" FontSize="11.5" TextTrimming="CharacterEllipsis"/>
                          </StackPanel>
                          <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="10,0,0,0">
                            <Button Style="{StaticResource BtnPrimary}" Content="Import it anyway" Tag="{Binding ImportTag}" Visibility="{Binding ImportVis}" Margin="0,0,6,0"/>
                            <Button Style="{StaticResource BtnGhost}" Content="Stop following" Tag="{Binding ForgetTag}" ToolTip="Stop tracking this pick here (nothing changes in Radarr)"/>
                          </StackPanel>
                        </Grid>
                      </DataTemplate>
                    </ItemsControl.ItemTemplate>
                  </ItemsControl>
                </StackPanel>
              </Border>
            </StackPanel>
            <Grid>
              <ListBox x:Name="lbUpgrades" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource PlainItem}"
                       ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.ScrollUnit="Pixel">
                <ListBox.ItemTemplate>
                  <DataTemplate>
                    <Border Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="10" Padding="12,10" Margin="0,0,10,8">
                      <Grid>
                        <Grid.ColumnDefinitions><ColumnDefinition Width="66"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                        <Border Width="54" Height="81" CornerRadius="4" Background="#D8CCB7" HorizontalAlignment="Left">
                          <Border CornerRadius="4"><Border.Background><ImageBrush ImageSource="{Binding Poster}" Stretch="UniformToFill"/></Border.Background></Border>
                        </Border>
                        <StackPanel Grid.Column="1" VerticalAlignment="Center" Margin="4,0,12,0">
                          <StackPanel Orientation="Horizontal">
                            <Border Background="{Binding QBrush}" CornerRadius="3" Padding="7,1" Margin="0,0,10,0" VerticalAlignment="Center">
                              <TextBlock Text="{Binding Quality}" Foreground="White" FontSize="11" FontWeight="Bold"/>
                            </Border>
                            <TextBlock Text="{Binding Title}" FontFamily="Georgia" FontSize="17" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
                          </StackPanel>
                          <TextBlock Text="{Binding Sub}" Foreground="{StaticResource Muted}" Margin="0,5,0,0" TextTrimming="CharacterEllipsis"/>
                          <TextBlock Text="{Binding RadarrText}" Foreground="{Binding RadarrBrush}" Margin="0,3,0,0" TextWrapping="Wrap"/>
                        </StackPanel>
                        <WrapPanel Grid.Column="2" VerticalAlignment="Center" MaxWidth="430" HorizontalAlignment="Right">
                          <Button Style="{StaticResource BtnPrimary}" Content="Choose a copy…" Tag="{Binding ChooseTag}" Visibility="{Binding SearchVis}" Margin="0,0,6,6" ToolTip="See every copy your indexers have — size, quality, seeders — and pick the one to download"/>
                          <Button Style="{StaticResource BtnGhost}" Content="Add to Radarr" Tag="{Binding AddTag}" Visibility="{Binding AddVis}" Margin="0,0,6,6"/>
                          <Button Style="{StaticResource BtnGhost}" Content="Open folder" Tag="{Binding FolderTag}" Margin="0,0,6,6"/>
                          <Button Style="{StaticResource BtnGhost}" Content="Details" Tag="{Binding DetailTag}" Margin="0,0,6,6"/>
                        </WrapPanel>
                      </Grid>
                    </Border>
                  </DataTemplate>
                </ListBox.ItemTemplate>
              </ListBox>
              <TextBlock x:Name="txtUpEmpty" Visibility="Collapsed" FontFamily="Georgia" FontStyle="Italic" FontSize="20" Foreground="{StaticResource Muted}"
                         HorizontalAlignment="Center" VerticalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" MaxWidth="480"/>
            </Grid>
          </DockPanel>
        </TabItem>

        <!-- ===== Stats ===== -->
        <TabItem>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="spStats" Margin="26,10,12,20">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="txtStatsTitle" Text="The numbers" Style="{StaticResource H1}" VerticalAlignment="Center" Margin="0,0,24,0"/>
                <RadioButton x:Name="rbStatsAll" GroupName="statmode" Style="{StaticResource Seg}" Content="All time" IsChecked="True" VerticalAlignment="Center" FontSize="14"/>
                <RadioButton x:Name="rbStatsYear" GroupName="statmode" Style="{StaticResource Seg}" Content="★  Year in review" VerticalAlignment="Center" FontSize="14"/>
              </StackPanel>
              <!-- ===== Year in review ===== -->
              <StackPanel x:Name="spYear" Visibility="Collapsed">
                <WrapPanel Margin="0,8,0,4">
                  <ComboBox x:Name="cbYear" Width="120" Margin="0,0,10,6"/>
                  <Button x:Name="btnYearExport" Style="{StaticResource BtnGhost}" Content="Export as a web page" Margin="0,0,0,6"/>
                </WrapPanel>
                <Border Background="{StaticResource Teal}" CornerRadius="12" Padding="30,24" Margin="0,8,14,16">
                  <StackPanel>
                    <TextBlock x:Name="txtYearKicker" Foreground="#A6F6EBD9" FontSize="12" Text="Y O U R   Y E A R   I N   F I L M"/>
                    <TextBlock x:Name="txtYearHero" FontFamily="Georgia" FontSize="32" Foreground="{StaticResource Cream}" TextWrapping="Wrap" Margin="0,8,0,0"/>
                    <TextBlock x:Name="txtYearHeroSub" Foreground="#D9F6EBD9" FontSize="15" TextWrapping="Wrap" Margin="0,8,0,0"/>
                  </StackPanel>
                </Border>
                <ItemsControl x:Name="icYearCards">
                  <ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="4"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                  <ItemsControl.ItemTemplate>
                    <DataTemplate>
                      <Border Style="{StaticResource CardBox}">
                        <StackPanel>
                          <TextBlock Text="{Binding Label}" Foreground="#7B7266" FontSize="11" FontWeight="Bold"/>
                          <TextBlock Text="{Binding Value}" FontFamily="Georgia" FontSize="22" Foreground="{Binding Brush}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                          <TextBlock Text="{Binding Sub}" Foreground="#9C9385" FontSize="12" TextWrapping="Wrap" Margin="0,2,0,0"/>
                        </StackPanel>
                      </Border>
                    </DataTemplate>
                  </ItemsControl.ItemTemplate>
                </ItemsControl>
                <ItemsControl x:Name="icYearLists">
                  <ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="4"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                  <ItemsControl.ItemTemplate>
                    <DataTemplate>
                      <Border Style="{StaticResource CardBox}">
                        <StackPanel>
                          <TextBlock Text="{Binding Title}" Style="{StaticResource H2}"/>
                          <ItemsControl ItemsSource="{Binding Rows}" ItemTemplate="{StaticResource BarRow}"/>
                        </StackPanel>
                      </Border>
                    </DataTemplate>
                  </ItemsControl.ItemTemplate>
                </ItemsControl>
                <TextBlock x:Name="capYearFilms" Text="EVERYTHING YOU WATCHED" Style="{StaticResource Cap}" Margin="2,8,0,4"/>
                <ItemsControl x:Name="icYearFilms" ItemTemplate="{StaticResource FilmTile}">
                  <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                </ItemsControl>
                <TextBlock x:Name="txtYearEmpty" Visibility="Collapsed" FontFamily="Georgia" FontStyle="Italic" FontSize="18" Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="2,10,0,0"/>
              </StackPanel>
              <StackPanel x:Name="spStatsAll">
              <TextBlock x:Name="txtStatsSub" Foreground="{StaticResource Muted}" Margin="0,4,0,16"/>
              <ItemsControl x:Name="icStatCards">
                <ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid x:Name="ugStatCards" Columns="6"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                <ItemsControl.ItemTemplate>
                  <DataTemplate>
                    <Border Style="{StaticResource CardBox}">
                      <StackPanel>
                        <TextBlock Text="{Binding Value}" FontFamily="Georgia" FontSize="28" Foreground="{Binding Brush}"/>
                        <TextBlock Text="{Binding Label}" Foreground="#7B7266" Margin="0,2,0,0"/>
                        <TextBlock Text="{Binding Sub}" Foreground="#9C9385" FontSize="11.5" TextWrapping="Wrap"/>
                      </StackPanel>
                    </Border>
                  </DataTemplate>
                </ItemsControl.ItemTemplate>
              </ItemsControl>
              <UniformGrid x:Name="ugCharts" Columns="2" Margin="0,4,0,0"/>
              <TextBlock Text="Top lists" Style="{StaticResource H2}" Margin="0,10,0,10"/>
              <ItemsControl x:Name="icStatCharts">
                <ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="4"/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
                <ItemsControl.ItemTemplate>
                  <DataTemplate>
                    <Border Style="{StaticResource CardBox}">
                      <StackPanel>
                        <TextBlock Text="{Binding Title}" Style="{StaticResource H2}"/>
                        <ItemsControl ItemsSource="{Binding Rows}" ItemTemplate="{StaticResource BarRow}"/>
                      </StackPanel>
                    </Border>
                  </DataTemplate>
                </ItemsControl.ItemTemplate>
              </ItemsControl>
              </StackPanel>
            </StackPanel>
          </ScrollViewer>
        </TabItem>

        <!-- ===== Utilities ===== -->
        <TabItem>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="26,10,26,24">
              <TextBlock Text="Utilities" Style="{StaticResource H1}"/>
              <TextBlock Text="Exports, housekeeping and your data." Foreground="{StaticResource Muted}" Margin="0,2,0,6"/>
              <TextBlock Text="EXPORT" Style="{StaticResource Cap}" Margin="2,14,0,8"/>
              <UniformGrid Columns="3">
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Web catalogue" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnExportHtml" Style="{StaticResource BtnPrimary}" Content="Export web catalogue" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="A single web page of your whole library — posters, plots and search — to open on any phone, tablet or browser." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Printable list" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilPrint" Style="{StaticResource BtnPrimary}" Content="Make a list" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="A tidy page of one shelf or your whole collection — sorted how you like, with tick boxes to mark off. Print it or save it as a PDF." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Library spreadsheet" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnExportCsv" Style="{StaticResource BtnGhost}" Content="Export CSV" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Every film with its year, shelf, genres, rating, quality, size and watched status, as a CSV file for Excel." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
              </UniformGrid>
              <TextBlock Text="LIBRARY" Style="{StaticResource Cap}" Margin="2,10,0,8"/>
              <UniformGrid Columns="3">
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Health report" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilHealthHtml" Style="{StaticResource BtnGhost}" Content="Export health report" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="A searchable web page of everything the Health checks found, grouped by problem — ready to print." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Refresh all film info" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilRefetch" Style="{StaticResource BtnGhost}" Content="Refresh all" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Fetch every film's details, posters and cast again from TMDb — useful if TMDb has corrected something. Your ratings and notes aren't touched." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Hidden shelves" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUnhide" Style="{StaticResource BtnGhost}" Content="Show all hidden shelves" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Shelves you've hidden (right-click a shelf → Hide) stay out of every list. Bring them all back here." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
              </UniformGrid>
              <TextBlock Text="YOUR DATA" Style="{StaticResource Cap}" Margin="2,10,0,8"/>
              <UniformGrid Columns="3">
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Back up my data" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilBackup" Style="{StaticResource BtnPrimary}" Content="Back up now" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Saves your watched history, ratings, notes, watchlist, settings and film info into one .zip file. Keep it somewhere safe (it includes your TMDb and Radarr keys)." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Restore from backup" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilRestore" Style="{StaticResource BtnGhost}" Content="Restore…" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Put a backup back. You see what is in it first, choose which parts to restore, and your data as it is now is saved before anything changes." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Move to my other PC" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilSend" Style="{StaticResource BtnGhost}" Content="Send to my other PC…" Margin="0,0,8,0"/>
                      <Button x:Name="btnUtilBring" Style="{StaticResource BtnGhost}" Content="Bring in…" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Take your watched history, ratings, notes and settings to Picture House on another PC. Bringing it in merges with that PC's — nothing is lost." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
              </UniformGrid>
              <TextBlock Text="HOUSEKEEPING" Style="{StaticResource Cap}" Margin="2,10,0,8"/>
              <UniformGrid Columns="3">
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Log file" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnUtilLog" Style="{StaticResource BtnGhost}" Content="Open the log" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Picture House notes problems here — handy if something isn't working as it should." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource CardBox}">
                  <DockPanel>
                    <TextBlock DockPanel.Dock="Top" Text="Data folder" Style="{StaticResource H2}"/>
                    <WrapPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
                      <Button x:Name="btnOpenData" Style="{StaticResource BtnGhost}" Content="Open data folder" Margin="0,0,8,0"/>
                    </WrapPanel>
                    <TextBlock Text="Everything Picture House stores lives in %APPDATA%\Picture House on this PC, never beside the app, so updates and rebuilds can't touch it." Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19"/>
                  </DockPanel>
                </Border>
              </UniformGrid>
            </StackPanel>
          </ScrollViewer>
        </TabItem>

        <!-- ===== Settings ===== -->
        <TabItem>
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="26,10,26,24">
              <Grid Margin="0,0,0,6">
                <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock Text="Settings" Style="{StaticResource H1}"/>
                  <TextBlock Text="Changes take effect when you press Save." Foreground="{StaticResource Muted}" Margin="0,2,0,0"/>
                </StackPanel>
                <WrapPanel Grid.Column="1" VerticalAlignment="Bottom">
                  <Button x:Name="btnSaveSettings" Style="{StaticResource BtnPrimary}" Content="Save settings" Margin="0,0,8,0"/>
                  <Button x:Name="btnSaveScan" Style="{StaticResource BtnGhost}" Content="Save and rescan" Margin="0"/>
                </WrapPanel>
              </Grid>
              <TextBlock x:Name="txtWelcome" Foreground="{StaticResource Accent}" TextWrapping="Wrap" Margin="0,6,0,8" FontSize="14" Visibility="Collapsed"
                         Text="Welcome! Start by adding the NAS folder that holds your film folders (for example \\NAS\video\Films), then press Save and Rescan."/>
              <Grid x:Name="gridSettings" Margin="0,12,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition x:Name="colSettings2" Width="*"/><ColumnDefinition x:Name="colSettings3" Width="*"/></Grid.ColumnDefinitions>
                <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
                <StackPanel x:Name="spSettingsLeft">
                  <TextBlock Text="YOUR LIBRARY" Style="{StaticResource Cap}" Margin="2,0,0,8"/>
              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14">
                <StackPanel>
                  <TextBlock Text="Film folders on the NAS" Style="{StaticResource H2}"/>
                  <TextBlock Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,0,0,10"
                             Text="Add the top-level folder(s). Every sub-folder becomes a shelf (Action, Comedy, Kids…). Folders inside a shelf that have no film of their own become sub-shelves. A UNC path (\\NAS\share\Films) is best — mapped drive letters work too."/>
                  <ListBox x:Name="lbRoots" Height="110" Background="{StaticResource Paper}" BorderBrush="{StaticResource Line}"/>
                  <Grid Margin="0,8,0,0">
                    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                    <TextBox x:Name="txtRootAdd" Style="{StaticResource Field}"/>
                    <StackPanel Grid.Column="1" Orientation="Horizontal" Margin="8,0,0,0">
                      <Button x:Name="btnRootAdd" Style="{StaticResource BtnGhost}" Content="Add" Margin="0,0,6,0"/>
                      <Button x:Name="btnRootBrowse" Style="{StaticResource BtnGhost}" Content="Browse…" Margin="0,0,6,0"/>
                      <Button x:Name="btnRootRemove" Style="{StaticResource BtnGhost}" Content="Remove selected" Margin="0"/>
                    </StackPanel>
                  </Grid>
                  <CheckBox x:Name="chkUseNfo" Content="Read .nfo files and local artwork (poster.jpg, fanart.jpg) when the NAS has them" Margin="0,12,0,0"/>
                  <TextBlock Text="VIDEO FILE TYPES" Style="{StaticResource Cap}"/>
                  <TextBox x:Name="txtExts" Style="{StaticResource Field}"/>
                  <TextBlock Text="FOLDERS TO IGNORE" Style="{StaticResource Cap}"/>
                  <TextBox x:Name="txtIgnore" Style="{StaticResource Field}" ToolTip="Folder names (separated by commas) that are skipped wherever they appear on the NAS — never shown as shelves or films"/>
                </StackPanel>
              </Border>

              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14">
                <StackPanel>
                  <TextBlock Text="Playing films" Style="{StaticResource H2}"/>
                  <TextBlock Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,0,0,8" Text="Leave blank to use whatever Windows opens video files with."/>
                  <Grid>
                    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                    <TextBox x:Name="txtPlayer" Style="{StaticResource Field}"/>
                    <StackPanel Grid.Column="1" Orientation="Horizontal" Margin="8,0,0,0">
                      <Button x:Name="btnPlayerBrowse" Style="{StaticResource BtnGhost}" Content="Browse…" Margin="0,0,6,0"/>
                      <Button x:Name="btnPlayerDetect" Style="{StaticResource BtnGhost}" Content="Find Zoom Player" Margin="0"/>
                    </StackPanel>
                  </Grid>
                  <CheckBox x:Name="chkWatchedOnPlay" Content="Mark a film as watched when I press Play" Margin="0,12,0,0"/>
                </StackPanel>
              </Border>

              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14">
                <StackPanel>
                  <TextBlock Text="Look" Style="{StaticResource H2}"/>
                  <TextBlock Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,0,0,8" Text="The cream look, a dark one for evenings, or the same as Windows. A new look is used the next time Picture House starts."/>
                  <StackPanel Orientation="Horizontal">
                    <RadioButton x:Name="rbLookLight" GroupName="Look" Content="Light" Margin="0,0,18,0" Foreground="{StaticResource Ink}"/>
                    <RadioButton x:Name="rbLookDark" GroupName="Look" Content="Dark" Margin="0,0,18,0" Foreground="{StaticResource Ink}"/>
                    <RadioButton x:Name="rbLookSystem" GroupName="Look" Content="Follow Windows" Foreground="{StaticResource Ink}"/>
                  </StackPanel>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14" BorderBrush="#E7B7AC">
                <StackPanel>
                  <TextBlock Text="Start again" Style="{StaticResource H2}"/>
                  <TextBlock Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="19" Margin="0,0,0,10"
                             Text="Two separate resets. Neither touches the NAS — no films or folders are ever deleted."/>
                  <Grid Margin="0,0,0,10">
                    <Grid.ColumnDefinitions><ColumnDefinition Width="150"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                    <Button x:Name="btnClearAll" Style="{StaticResource BtnPrimary}" Content="Clear all data…" HorizontalAlignment="Left" VerticalAlignment="Top"/>
                    <TextBlock Grid.Column="1" Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="18" VerticalAlignment="Center"
                               Text="Film list, film info, posters, collections, people, and your watched history, ratings and notes — as if no scan had been done. Settings are kept. Offers a backup first."/>
                  </Grid>
                  <Grid>
                    <Grid.ColumnDefinitions><ColumnDefinition Width="150"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                    <Button x:Name="btnClearSettings" Style="{StaticResource BtnPrimary}" Content="Clear settings…" HorizontalAlignment="Left" VerticalAlignment="Top"/>
                    <TextBlock Grid.Column="1" Foreground="{StaticResource Muted}" TextWrapping="Wrap" LineHeight="18" VerticalAlignment="Center"
                               Text="NAS folders, API keys and addresses, player, folders to ignore, hidden shelves — back to first-run. Your films, info and watched history are kept."/>
                  </Grid>
                </StackPanel>
              </Border>
                </StackPanel>
                <StackPanel x:Name="spSettingsRight" Grid.Column="1">
                  <TextBlock Text="ONLINE SERVICES" Style="{StaticResource Cap}" Margin="2,0,0,8"/>
              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14">
                <StackPanel>
                  <TextBlock Text="TMDb (film info and posters)" Style="{StaticResource H2}"/>
                  <TextBlock Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,0,0,8"
                             Text="Paste either your v3 API key or the v4 read access token from themoviedb.org → Settings → API."/>
                  <Grid>
                    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                    <PasswordBox x:Name="pwTmdb" Padding="8,6" BorderBrush="{StaticResource Line}" Background="{StaticResource Card}"/>
                    <StackPanel Grid.Column="1" Orientation="Horizontal" Margin="8,0,0,0">
                      <Button x:Name="btnTmdbTest" Style="{StaticResource BtnGhost}" Content="Test" Margin="0,0,6,0"/>
                      <Button x:Name="btnTmdbGetKey" Style="{StaticResource BtnGhost}" Content="Get a free API key ↗" Margin="0"
                              ToolTip="Opens themoviedb.org. Sign in (or create a free account), then copy the API Key or API Read Access Token."/>
                    </StackPanel>
                  </Grid>
                  <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                    <TextBlock Text="Language" VerticalAlignment="Center" Margin="0,0,8,0"/>
                    <TextBox x:Name="txtLang" Style="{StaticResource Field}" Width="90"/>
                    <TextBlock Text="Certificate region" VerticalAlignment="Center" Margin="18,0,8,0"/>
                    <TextBox x:Name="txtRegion" Style="{StaticResource Field}" Width="60"/>
                  </StackPanel>
                  <CheckBox x:Name="chkAutoFetch" Content="After a rescan, fetch info for new films automatically" Margin="0,12,0,0"/>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14">
                <StackPanel>
                  <TextBlock Text="Radarr and Seerr" Style="{StaticResource H2}"/>
                  <TextBlock Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,0,0,8"
                             Text="Optional. Lets you send missing collection films to Radarr or Seerr, and compare Radarr with what is really on the NAS. Seerr's API key (Seerr → Settings → General) lets Picture House send requests directly."/>
                  <Grid>
                    <Grid.ColumnDefinitions><ColumnDefinition Width="110"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                    <Grid.RowDefinitions><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/></Grid.RowDefinitions>
                    <TextBlock Text="Radarr URL" VerticalAlignment="Center"/>
                    <TextBox x:Name="txtRadarrUrl" Grid.Column="1" Style="{StaticResource Field}" Margin="0,0,0,6"/>
                    <TextBlock Grid.Row="1" Text="API key" VerticalAlignment="Center"/>
                    <Grid Grid.Row="1" Grid.Column="1" Margin="0,0,0,6">
                      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                      <PasswordBox x:Name="pwRadarr" Padding="8,6" BorderBrush="{StaticResource Line}" Background="{StaticResource Card}"/>
                      <StackPanel Grid.Column="1" Orientation="Horizontal" Margin="8,0,0,0">
                        <Button x:Name="btnRadarrTest" Style="{StaticResource BtnGhost}" Content="Test Radarr" Margin="0,0,6,0"/>
                        <Button x:Name="btnRadarrLoad" Style="{StaticResource BtnGhost}" Content="Load quality profiles" Margin="0"/>
                      </StackPanel>
                    </Grid>
                    <TextBlock Grid.Row="2" Text="Quality profile" VerticalAlignment="Center"/>
                    <ComboBox x:Name="cbRadarrProfile" Grid.Row="2" Grid.Column="1" Margin="0,0,0,6" DisplayMemberPath="Name"/>
                    <TextBlock Grid.Row="4" Text="Seerr URL" VerticalAlignment="Center" Margin="0,2,0,0"/>
                    <TextBox x:Name="txtSeerrUrl" Grid.Row="4" Grid.Column="1" Style="{StaticResource Field}" Margin="0,8,0,6"/>
                    <TextBlock Grid.Row="5" Text="Seerr API key" VerticalAlignment="Center"/>
                    <Grid Grid.Row="5" Grid.Column="1">
                      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                      <PasswordBox x:Name="pwSeerr" Padding="8,6" BorderBrush="{StaticResource Line}" Background="{StaticResource Card}" ToolTip="Optional — Seerr → Settings → General → API Key"/>
                      <Button x:Name="btnSeerrTest" Grid.Column="1" Style="{StaticResource BtnGhost}" Content="Test Seerr" Margin="8,0,0,0"/>
                    </Grid>
                  </Grid>
                </StackPanel>
              </Border>
                </StackPanel>
                <StackPanel x:Name="spSettingsAbout" Grid.Column="2">
                  <TextBlock Text="VERSION HISTORY" Style="{StaticResource Cap}" Margin="2,0,0,8"/>
              <Border Style="{StaticResource CardBox}" Margin="0,0,0,14">
                <StackPanel>
                  <TextBlock Text="Version history" Style="{StaticResource H2}"/>
                  <TextBlock x:Name="txtAbout" TextWrapping="Wrap" LineHeight="20"/>
                </StackPanel>
              </Border>
                </StackPanel>
              </Grid>
            </StackPanel>
          </ScrollViewer>
        </TabItem>
      </TabControl>
    </Grid>

    <!-- ================= Film panel ================= -->
    <Border Grid.Column="2" Background="{StaticResource Card}" BorderBrush="{StaticResource Line}" BorderThickness="1,0,0,0">
      <Grid>
        <StackPanel x:Name="pnlNoSel" Visibility="Collapsed"/>
        <ScrollViewer x:Name="svDetail" Visibility="Collapsed" VerticalScrollBarVisibility="Auto">
          <StackPanel>
            <Grid Height="220">
              <Border x:Name="bdBackFallback" Background="{StaticResource Teal}"/>
              <Image x:Name="imgBackdrop" Stretch="UniformToFill"/>
              <Rectangle>
                <Rectangle.Fill>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                    <GradientStop Color="#00FFFCF6" Offset="0.35"/>
                    <GradientStop Color="#FFFFFCF6" Offset="1"/>
                  </LinearGradientBrush>
                </Rectangle.Fill>
              </Rectangle>
              <Button x:Name="btnCloseDetail" Content="✕" Width="30" Height="30" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="10" Cursor="Hand"
                      Background="#B31F1B16" Foreground="White" BorderThickness="0" ToolTip="Hide panel"/>
            </Grid>
            <Grid Margin="22,-110,22,0">
              <Grid.ColumnDefinitions><ColumnDefinition Width="124"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="bdDetailPoster" Width="124" Height="186" CornerRadius="5" Background="{StaticResource TealLight}" VerticalAlignment="Top" Cursor="Hand" ToolTip="Click for a bigger poster">
                <Border.Effect><DropShadowEffect BlurRadius="16" ShadowDepth="4" Direction="270" Opacity="0.35"/></Border.Effect>
                <Border CornerRadius="5"><Border.Background><ImageBrush x:Name="ibDetailPoster" Stretch="UniformToFill"/></Border.Background></Border>
              </Border>
              <StackPanel Grid.Column="1" Margin="16,112,0,0">
                <Border x:Name="bdDetailShelf" CornerRadius="9" Padding="9,2" HorizontalAlignment="Left" Cursor="Hand" ToolTip="Open this shelf">
                  <TextBlock x:Name="txtDetailShelf" Foreground="White" FontSize="11" FontWeight="SemiBold"/>
                </Border>
                <TextBlock x:Name="txtDetailYear" Foreground="{StaticResource Muted}" Margin="0,8,0,0" FontSize="13"/>
              </StackPanel>
            </Grid>
            <StackPanel Margin="22,12,22,24">
              <TextBlock x:Name="txtDetailTitle" FontFamily="Georgia" FontSize="27" TextWrapping="Wrap"/>
              <TextBlock x:Name="txtDetailTagline" FontFamily="Georgia" FontStyle="Italic" Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,0"/>
              <Border x:Name="bdDetailAwards" Visibility="Collapsed" Background="#F7EDD0" BorderBrush="#E3CF8F" BorderThickness="1" CornerRadius="6" Padding="10,7" Margin="0,10,0,0">
                <TextBlock x:Name="txtDetailAwards" Foreground="#6B5413" TextWrapping="Wrap" LineHeight="19" FontSize="12.5"/>
              </Border>
              <TextBlock x:Name="txtDetailMeta" Foreground="#4A433B" TextWrapping="Wrap" Margin="0,10,0,0"/>
              <WrapPanel x:Name="wpGenres" Margin="0,10,0,0"/>

              <Grid Margin="0,12,0,0">
                <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="0,0,22,0">
                  <TextBlock x:Name="txtDetailRating" FontFamily="Georgia" FontSize="26" Foreground="{StaticResource Teal}"/>
                  <TextBlock Text=" / 10 TMDb" Foreground="{StaticResource Muted}" VerticalAlignment="Bottom" Margin="2,0,0,5"/>
                </StackPanel>
                <StackPanel Grid.Column="1" VerticalAlignment="Center">
                  <TextBlock Text="MY RATING" Style="{StaticResource Cap}" Margin="0,0,0,0"/>
                  <StackPanel x:Name="spStars" Orientation="Horizontal" Cursor="Hand">
                    <TextBlock x:Name="star1" Tag="1" Text="☆" FontSize="22" Margin="0,0,2,0"/>
                    <TextBlock x:Name="star2" Tag="2" Text="☆" FontSize="22" Margin="0,0,2,0"/>
                    <TextBlock x:Name="star3" Tag="3" Text="☆" FontSize="22" Margin="0,0,2,0"/>
                    <TextBlock x:Name="star4" Tag="4" Text="☆" FontSize="22" Margin="0,0,2,0"/>
                    <TextBlock x:Name="star5" Tag="5" Text="☆" FontSize="22"/>
                  </StackPanel>
                </StackPanel>
              </Grid>

              <WrapPanel Margin="0,16,0,0">
                <Button x:Name="btnPlay" Style="{StaticResource BtnPrimary}" Content="▶   Play" Margin="0,0,8,8" FontSize="14" Padding="22,9"/>
                <ToggleButton x:Name="tgWatched" Style="{StaticResource Chip}" Content="✓  Watched" Margin="0,0,6,8"/>
                <ToggleButton x:Name="tgFav" Style="{StaticResource Chip}" Content="♥  Favourite" Margin="0,0,6,8"/>
                <ToggleButton x:Name="tgWatchlist" Style="{StaticResource Chip}" Content="⌚  Watchlist" Margin="0,0,6,8"/>
                <Button x:Name="btnMore" Style="{StaticResource BtnGhost}" Content="More  ▾" Margin="0,0,6,8" ToolTip="Trailer, open folder, TMDb / IMDb, refresh info, fix match, move to shelf"/>
              </WrapPanel>
              <!-- these live in the More menu now; kept (hidden) so everything that updates them still works -->
              <WrapPanel x:Name="wpDetailExtras" Margin="0,2,0,0" Visibility="Collapsed">
                <Button x:Name="btnFolder" Style="{StaticResource BtnGhost}" Content="Open folder"/>
                <Button x:Name="btnTrailer" Style="{StaticResource BtnGhost}" Content="Trailer"/>
                <Button x:Name="btnTmdb" Style="{StaticResource BtnGhost}" Content="TMDb"/>
                <Button x:Name="btnImdb" Style="{StaticResource BtnGhost}" Content="IMDb"/>
                <Button x:Name="btnFetchOne" Style="{StaticResource BtnGhost}" Content="Refresh info"/>
                <Button x:Name="btnFixMatch" Style="{StaticResource BtnGhost}" Content="Fix match…"/>
                <Button x:Name="btnMove" Style="{StaticResource BtnGhost}" Content="Move to shelf ▾"/>
              </WrapPanel>

              <Border x:Name="bdCollection" Background="#EFE6D6" CornerRadius="8" Padding="14,10" Margin="0,12,0,0" Cursor="Hand" Visibility="Collapsed">
                <StackPanel>
                  <TextBlock x:Name="txtCollTitle" FontWeight="SemiBold" TextWrapping="Wrap"/>
                  <TextBlock x:Name="txtCollOwned" Foreground="{StaticResource Muted}" FontSize="12" Margin="0,2,0,0"/>
                </StackPanel>
              </Border>

              <TextBlock Text="STORY" Style="{StaticResource Cap}"/>
              <TextBlock x:Name="txtDetailPlot" TextWrapping="Wrap" LineHeight="20" Foreground="#2E2924"/>

              <TextBlock x:Name="capCrew" Text="DIRECTED BY" Style="{StaticResource Cap}"/>
              <WrapPanel x:Name="wpDirectors"/>
              <TextBlock x:Name="txtWriters" Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,0"/>

              <TextBlock x:Name="capCast" Text="CAST" Style="{StaticResource Cap}"/>
              <ItemsControl x:Name="icCast" ItemTemplate="{StaticResource CastCard}">
                <ItemsControl.ItemsPanel><ItemsPanelTemplate><WrapPanel/></ItemsPanelTemplate></ItemsControl.ItemsPanel>
              </ItemsControl>

              <TextBlock Text="MY NOTES" Style="{StaticResource Cap}"/>
              <TextBox x:Name="txtNotes" Style="{StaticResource Field}" AcceptsReturn="True" TextWrapping="Wrap" MinHeight="60" VerticalContentAlignment="Top"/>
              <TextBlock x:Name="txtHistory" Foreground="{StaticResource Muted}" FontSize="12" Margin="0,6,0,0" TextWrapping="Wrap"/>

              <TextBlock Text="ON THE NAS" Style="{StaticResource Cap}"/>
              <TextBox x:Name="txtFile" IsReadOnly="True" TextWrapping="Wrap" BorderThickness="0" Background="Transparent" Foreground="#4A433B" FontFamily="Consolas" FontSize="11.5"/>
              <TextBlock x:Name="txtFileInfo" Foreground="{StaticResource Muted}" TextWrapping="Wrap" Margin="0,4,0,0"/>
            </StackPanel>
          </StackPanel>
        </ScrollViewer>
      </Grid>
    </Border>

    <!-- ================= Status bar ================= -->
    <Border Grid.Row="1" Grid.ColumnSpan="3" Background="#1F1B17">
      <Grid Margin="14,0">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/>
        </Grid.ColumnDefinitions>
        <TextBlock x:Name="txtStatus" Foreground="#F6EBD9" FontSize="12" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,16,0"/>
        <!-- busy pill: what's running, a proper progress bar, percentage and Cancel -->
        <Border x:Name="bdBusy" Grid.Column="1" Visibility="Collapsed" Background="#3A322B" CornerRadius="14" Padding="14,4,5,4" VerticalAlignment="Center">
          <StackPanel Orientation="Horizontal">
            <Ellipse Width="8" Height="8" Fill="#C8432B" VerticalAlignment="Center" Margin="0,0,9,0">
              <Ellipse.Triggers>
                <EventTrigger RoutedEvent="Loaded">
                  <BeginStoryboard><Storyboard RepeatBehavior="Forever" AutoReverse="True">
                    <DoubleAnimation Storyboard.TargetProperty="Opacity" From="1" To="0.25" Duration="0:0:0.7"/>
                  </Storyboard></BeginStoryboard>
                </EventTrigger>
              </Ellipse.Triggers>
            </Ellipse>
            <TextBlock x:Name="txtBusyLabel" Foreground="#F6EBD9" FontWeight="SemiBold" FontSize="12.5" VerticalAlignment="Center" Margin="0,0,12,0"/>
            <ProgressBar x:Name="pbBusy" Width="300" Height="10" Minimum="0" Maximum="100" VerticalAlignment="Center">
              <ProgressBar.Template>
                <ControlTemplate TargetType="ProgressBar">
                  <Border x:Name="PART_Track" CornerRadius="5" Background="#5A5047" ClipToBounds="True">
                    <Grid ClipToBounds="True">
                      <Border x:Name="PART_Indicator" CornerRadius="5" Background="#C8432B" HorizontalAlignment="Left"/>
                      <Border x:Name="sweep" Width="90" CornerRadius="5" Background="#C8432B" HorizontalAlignment="Left" Visibility="Collapsed">
                        <Border.RenderTransform><TranslateTransform X="-90"/></Border.RenderTransform>
                      </Border>
                    </Grid>
                  </Border>
                  <ControlTemplate.Triggers>
                    <Trigger Property="IsIndeterminate" Value="True">
                      <Setter TargetName="sweep" Property="Visibility" Value="Visible"/>
                      <Setter TargetName="PART_Indicator" Property="Visibility" Value="Collapsed"/>
                      <Trigger.EnterActions>
                        <BeginStoryboard x:Name="sbSweep"><Storyboard RepeatBehavior="Forever">
                          <DoubleAnimation Storyboard.TargetName="sweep" Storyboard.TargetProperty="(UIElement.RenderTransform).(TranslateTransform.X)" From="-90" To="300" Duration="0:0:1.4"/>
                        </Storyboard></BeginStoryboard>
                      </Trigger.EnterActions>
                      <Trigger.ExitActions><StopStoryboard BeginStoryboardName="sbSweep"/></Trigger.ExitActions>
                    </Trigger>
                  </ControlTemplate.Triggers>
                </ControlTemplate>
              </ProgressBar.Template>
            </ProgressBar>
            <TextBlock x:Name="txtBusyPct" Foreground="#F6EBD9" FontSize="12" FontWeight="SemiBold" Margin="10,0,0,0" MinWidth="34" VerticalAlignment="Center"/>
            <Button x:Name="btnCancel" Content="Cancel" Margin="4,0,0,0" Padding="12,3" FontSize="12" Cursor="Hand" Foreground="#F6EBD9">
              <Button.Template>
                <ControlTemplate TargetType="Button">
                  <Border x:Name="b" Background="#4A423A" CornerRadius="11" Padding="{TemplateBinding Padding}">
                    <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                  </Border>
                  <ControlTemplate.Triggers>
                    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#C8432B"/></Trigger>
                  </ControlTemplate.Triggers>
                </ControlTemplate>
              </Button.Template>
            </Button>
          </StackPanel>
        </Border>
        <TextBlock x:Name="txtTotals" Grid.Column="2" Foreground="#AAF6EBD9" FontSize="12" Margin="18,0,0,0" VerticalAlignment="Center"/>
      </Grid>
    </Border>

    <!-- ================= Notifications (bottom-right) ================= -->
    <StackPanel x:Name="spToasts" Grid.Row="0" Grid.Column="1" Grid.ColumnSpan="2" HorizontalAlignment="Right" VerticalAlignment="Bottom"
                Margin="0,0,24,18" Panel.ZIndex="50" Width="400"/>

    <!-- ================= Big poster viewer ================= -->
    <Grid x:Name="gridBigPoster" Grid.RowSpan="2" Grid.ColumnSpan="3" Visibility="Collapsed" Background="#E61F1B17" Cursor="Hand">
      <Grid Margin="60,40,60,36">
        <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <Image x:Name="imgBigPoster" Stretch="Uniform" StretchDirection="Both" RenderOptions.BitmapScalingMode="HighQuality">
          <Image.Effect><DropShadowEffect BlurRadius="40" ShadowDepth="10" Direction="270" Opacity="0.6"/></Image.Effect>
        </Image>
        <StackPanel Grid.Row="1" HorizontalAlignment="Center" Margin="0,18,0,0">
          <TextBlock x:Name="txtBigPosterTitle" FontFamily="Georgia" FontSize="24" Foreground="#F6EBD9" HorizontalAlignment="Center" TextAlignment="Center"/>
          <TextBlock x:Name="txtBigPosterNote" Foreground="#99F6EBD9" FontSize="12" HorizontalAlignment="Center" Margin="0,4,0,0" Text="Click anywhere or press Esc to close"/>
        </StackPanel>
      </Grid>
      <Border Width="36" Height="36" CornerRadius="18" Background="#33F6EBD9" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,16,20,0">
        <TextBlock Text="✕" Foreground="#F6EBD9" FontSize="16" HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
    </Grid>
  </Grid>
</Window>
'@
[xml]$Xaml = Convert-PHColour ($XamlText.Replace('<!--COMBOSTYLES-->', $ComboStyles))

